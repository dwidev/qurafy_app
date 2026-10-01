import 'dart:async';
import 'dart:developer';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/extensions/remote_message_extension.dart';
import '../../../../core/services/base_push_notification_service.dart';
import '../../../../core/services/reminder_notification_presenter.dart';
import '../../../../core/services/reminder_push_notification_service.dart';
import '../../domain/entities/reminder_push_payload.dart';
import '../../domain/usecases/disable_reminders_use_case.dart';
import '../../domain/usecases/record_reminder_opened_use_case.dart';
import '../../domain/usecases/register_device_use_case.dart';
import 'reminder_push_event.dart';
import 'reminder_push_state.dart';

/// Pekerjaan yang lahir dari push, bukan dari layar: menyegarkan token
/// perangkat, mencatat ketukan, merender notifikasi yang tiba di depan, dan
/// menjalankan aksi "matikan" dari notifikasi.
///
/// Dipisah dari `ReminderSettingsBloc` karena pekerjaan ini hidup selama
/// aplikasi berjalan, sedangkan layar pengaturan hanya hidup saat dibuka.
@injectable
class ReminderPushBloc extends Bloc<ReminderPushEvent, ReminderPushState> {
  final RegisterDeviceUseCase _registerDevice;
  final RecordReminderOpenedUseCase _recordOpened;
  final DisableRemindersUseCase _disableReminders;
  final ReminderPushNotificationService _pushService;
  final ReminderNotificationPresenter _presenter;

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<ReminderPushPayload>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<ReminderNotificationAction>? _actionSubscription;

  ReminderPushBloc(
    this._registerDevice,
    this._recordOpened,
    this._disableReminders,
    this._pushService,
    this._presenter,
  ) : super(const ReminderPushState()) {
    on<ReminderPushStarted>(_onStarted);
    on<ReminderDeviceTokenReceived>(_onTokenReceived);
    on<ReminderNotificationOpened>(_onNotificationOpened);
    on<ReminderDisableRequested>(_onDisableRequested);
    on<ReminderPushNavigationConsumed>(_onNavigationConsumed);

    // Token didaftarkan begitu didapat dan setiap kali berubah. Ini terpisah
    // dari pilihan pengingat: mendaftarkan token tidak menyalakan pengingat
    // apa pun, dan justru membuat langkah "nyalakan pengingat" tinggal satu
    // panggilan.
    _tokenSubscription = _pushService.onTokenRefresh.listen(
      (token) => add(ReminderDeviceTokenReceived(token)),
    );
    _openedSubscription = _pushService.onReminderOpened.listen(
      (payload) => add(ReminderNotificationOpened(payload)),
    );
    _foregroundSubscription = _pushService.onForegroundMessage.listen(
      _onForegroundMessage,
    );
    _actionSubscription = _presenter.onAction.listen(_onNotificationAction);
  }

  @override
  Future<void> close() async {
    await _tokenSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    await _actionSubscription?.cancel();
    return super.close();
  }

  Future<void> _onStarted(
    ReminderPushStarted event,
    Emitter<ReminderPushState> emit,
  ) async {
    final token = await _pushService.getToken();
    log(token ?? "empty");
    if (token != null && token.isNotEmpty) {
      add(ReminderDeviceTokenReceived(token));
    }

    final initial = await _pushService.getInitialReminderMessage();
    debugPrint('[push/rem] started initial=${initial?.reminderLogId}');
    if (initial != null) {
      add(ReminderNotificationOpened(initial, fromLaunch: true));
    }
  }

  Future<void> _onTokenReceived(
    ReminderDeviceTokenReceived event,
    Emitter<ReminderPushState> emit,
  ) async {
    final result = await _registerDevice(
      ReminderDeviceParams(
        token: event.token,
        platform: BasePushNotificationService.platformName,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(failureMessage: failure.message)),
      (_) => emit(state.copyWith(clearFailure: true)),
    );
  }

  Future<void> _onNotificationOpened(
    ReminderNotificationOpened event,
    Emitter<ReminderPushState> emit,
  ) async {
    final logId = event.payload.reminderLogId;

    if (logId != null && logId.isNotEmpty) {
      final result = await _recordOpened(logId);
      result.fold(
        (failure) => emit(state.copyWith(failureMessage: failure.message)),
        (_) => emit(state.copyWith(clearFailure: true)),
      );
    }

    emit(state.copyWith(shouldOpenToday: true));

    // Notifikasi yang dirender aplikasi tetap ada di shade sampai dibuang
    // sendiri; notifikasi dari system tray sudah hilang dengan sendirinya.
    await _presenter.dismiss(
      kind: event.payload.kind,
      reminderLogId: event.payload.reminderLogId,
    );
  }

  Future<void> _onDisableRequested(
    ReminderDisableRequested event,
    Emitter<ReminderPushState> emit,
  ) async {
    final result = await _disableReminders(event.kind);

    result.fold(
      (failure) => emit(state.copyWith(failureMessage: failure.message)),
      (_) => emit(state.copyWith(clearFailure: true)),
    );

    await _presenter.dismiss(
      kind: event.kind,
      reminderLogId: event.reminderLogId,
    );
  }

  void _onNavigationConsumed(
    ReminderPushNavigationConsumed event,
    Emitter<ReminderPushState> emit,
  ) {
    emit(state.copyWith(shouldOpenToday: false));
  }

  /// Pesan yang tiba saat aplikasi di depan dirender sendiri supaya tombol
  /// "Matikan pengingat" bisa dipasang. Teksnya dipakai apa adanya dari
  /// server: kalimat yang mengundang dijaga di satu tempat, dan menyalinnya
  /// ulang di aplikasi akan menyimpang begitu kalimatnya berubah.
  Future<void> _onForegroundMessage(RemoteMessage message) async {
    // Diagnostik sementara: mencatat setiap pesan yang tiba lewat jalur depan,
    // lengkap dengan waktu kirim dan keadaan lifecycle, untuk memastikan apakah
    // pesan lama diputar ulang saat aplikasi baru dibuka.
    debugPrint(
      '[push/rem] onMessage id=${message.messageId} sent=${message.sentTime} '
      'lifecycle=${WidgetsBinding.instance.lifecycleState} '
      'kind=${message.reminderKind}',
    );

    if (!message.isReminder) return;

    // Pesan yang tiba saat aplikasi tidak di depan sudah ditampilkan sistem
    // operasi. Merendernya lagi di sini menghasilkan dua kartu untuk satu
    // peristiwa, jadi hanya pesan yang benar-benar tiba di depan yang dirender.
    if (!_pushService.isAppInForeground) {
      debugPrint('[push/rem] skip: aplikasi tidak di depan');
      return;
    }

    final notification = message.notification;
    if (notification == null) return;

    final title = notification.title;
    final body = notification.body;
    if (title == null || body == null) return;

    debugPrint('[push/rem] render log=${message.reminderLogId}');
    await _presenter.show(
      title: title,
      body: body,
      kind: message.reminderKind,
      reminderLogId: message.reminderLogId,
    );
  }

  Future<void> _onNotificationAction(ReminderNotificationAction action) async {
    switch (action.type) {
      case ReminderNotificationActionType.disable:
        add(
          ReminderDisableRequested(
            kind: action.kind,
            reminderLogId: action.reminderLogId,
          ),
        );
      case ReminderNotificationActionType.open:
        add(
          ReminderNotificationOpened(
            ReminderPushPayload(
              kind: action.kind,
              reminderLogId: action.reminderLogId,
            ),
          ),
        );
    }
  }
}

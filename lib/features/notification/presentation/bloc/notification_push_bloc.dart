import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/extensions/remote_message_extension.dart';
import '../../../../core/services/system_notification_presenter.dart';
import '../../../../core/services/system_push_notification_service.dart';
import '../../domain/entities/notification_push_payload.dart';
import '../../domain/entities/notification_update.dart';
import '../../domain/usecases/mark_notification_read_use_case.dart';
import '../../domain/usecases/update_notification_preferences_use_case.dart';
import 'notification_push_event.dart';
import 'notification_push_state.dart';

/// Pekerjaan yang lahir dari push pemberitahuan sistem, bukan dari layar:
/// menandai terbaca saat diketuk, membuka tujuan yang ditunjuk, merender pesan
/// yang tiba di depan, dan menjalankan aksi "matikan" pada mutiara ayat.
///
/// Dipisah dari `NotificationListBloc` karena pekerjaan ini hidup selama
/// aplikasi berjalan, sedangkan daftarnya hanya hidup saat layarnya dibuka.
@injectable
class NotificationPushBloc
    extends Bloc<NotificationPushEvent, NotificationPushState> {
  final SystemPushNotificationService _pushService;
  final SystemNotificationPresenter _presenter;
  final MarkNotificationReadUseCase _markRead;
  final UpdateNotificationPreferencesUseCase _updatePreferences;

  StreamSubscription<NotificationPushPayload>? _openedSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<SystemNotificationAction>? _actionSubscription;

  NotificationPushBloc(
    this._pushService,
    this._presenter,
    this._markRead,
    this._updatePreferences,
  ) : super(const NotificationPushState()) {
    on<NotificationPushStarted>(_onStarted);
    on<SystemNotificationOpened>(_onOpened);
    on<SystemNotificationDisabled>(_onDisabled);
    on<NotificationPushNavigationConsumed>(_onNavigationConsumed);

    _openedSubscription = _pushService.onSystemNotificationOpened.listen(
      (payload) => add(SystemNotificationOpened(payload)),
    );
    _foregroundSubscription = _pushService.onForegroundMessage.listen(
      _onForegroundMessage,
    );
    _actionSubscription = _presenter.onAction.listen(_onNotificationAction);
  }

  @override
  Future<void> close() async {
    await _openedSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    await _actionSubscription?.cancel();
    return super.close();
  }

  Future<void> _onStarted(
    NotificationPushStarted event,
    Emitter<NotificationPushState> emit,
  ) async {
    // Aplikasi bisa dibuka dari pemberitahuan yang belum sempat dibuka; ketukan
    // itu hanya terlihat lewat jalur ini.
    final initial = await _pushService.getInitialSystemNotification();
    debugPrint('[push/sys] started initial=${initial?.notificationId}');
    if (initial != null) add(SystemNotificationOpened(initial));
  }

  Future<void> _onOpened(
    SystemNotificationOpened event,
    Emitter<NotificationPushState> emit,
  ) async {
    final payload = event.payload;

    debugPrint(
      '[push/sys] opened notif=${payload.notificationId} '
      'category=${payload.category}',
    );

    // Dua jalur yang tidak boleh tertukar: pemberitahuan sistem dilaporkan
    // lewat `PATCH /notifications/:id`, sedangkan pengingat lewat
    // `POST /reminders/:id/opened` dengan `reminderLogId`.
    if (payload.hasNotificationId) {
      await _markRead(
        MarkNotificationReadParams(
          id: payload.notificationId!,
          category: payload.category,
        ),
      );
    }

    final target = payload.target;
    if (target != null) emit(state.copyWith(pendingTarget: target));

    // Notifikasi yang dirender aplikasi tetap ada di shade sampai dibuang
    // sendiri; notifikasi dari system tray sudah hilang dengan sendirinya.
    await _presenter.dismiss(notificationId: payload.notificationId);
  }

  /// Membisukan mutiara ayat dalam satu langkah, tanpa membaca keadaan lebih
  /// dulu — `category` pada payload itulah yang membuatnya bekerja
  /// (`BR-NOTIF-10`).
  Future<void> _onDisabled(
    SystemNotificationDisabled event,
    Emitter<NotificationPushState> emit,
  ) async {
    final payload = event.payload;
    final category = payload.category;
    if (category == null) return;

    final update = NotificationUpdate.forCategory(category, false);
    // Pengingat tidak dipadamkan dari sini: jalurnya `POST /reminders/disable`.
    if (update == null) return;

    await _updatePreferences(update);
    await _presenter.dismiss(notificationId: payload.notificationId);
  }

  void _onNavigationConsumed(
    NotificationPushNavigationConsumed event,
    Emitter<NotificationPushState> emit,
  ) {
    emit(state.copyWith(clearPendingTarget: true));
  }

  /// Pesan yang tiba saat aplikasi di depan dirender sendiri supaya tombol
  /// "Matikan" bisa dipasang. Teksnya dipakai apa adanya dari server: bahasa
  /// yang mengundang dijaga di satu tempat (`BR-NOTIF-3`), dan menyalinnya
  /// ulang di aplikasi akan menyimpang begitu kalimatnya berubah.
  Future<void> _onForegroundMessage(RemoteMessage message) async {
    // Diagnostik sementara: mencatat setiap pesan yang tiba lewat jalur depan,
    // lengkap dengan waktu kirim dan keadaan lifecycle, untuk memastikan apakah
    // pesan lama diputar ulang saat aplikasi baru dibuka.
    debugPrint(
      '[push/sys] onMessage id=${message.messageId} sent=${message.sentTime} '
      'lifecycle=${WidgetsBinding.instance.lifecycleState} '
      'category=${message.data['category']}',
    );

    if (!message.isSystemNotification) return;

    // Pesan yang tiba saat aplikasi tidak di depan sudah ditampilkan sistem
    // operasi. Merendernya lagi di sini menghasilkan dua kartu untuk satu
    // peristiwa, jadi hanya pesan yang benar-benar tiba di depan yang dirender.
    if (!_pushService.isAppInForeground) {
      debugPrint('[push/sys] skip: aplikasi tidak di depan');
      return;
    }

    final notification = message.notification;
    if (notification == null) return;

    final title = notification.title;
    final body = notification.body;
    if (title == null || body == null) return;

    final payload = NotificationPushPayload.fromData(message.data);

    debugPrint('[push/sys] render notif=${payload.notificationId}');
    await _presenter.show(
      title: title,
      body: body,
      category: payload.category,
      notificationId: payload.notificationId,
      verseKey: payload.verseKey,
    );
  }

  Future<void> _onNotificationAction(SystemNotificationAction action) async {
    final payload = NotificationPushPayload(
      category: action.category,
      notificationId: action.notificationId,
      verseKey: action.verseKey,
    );
    if (payload.category == null) return;

    switch (action.type) {
      case SystemNotificationActionType.disable:
        add(SystemNotificationDisabled(payload));
      case SystemNotificationActionType.open:
        add(SystemNotificationOpened(payload));
    }
  }
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/localization/localized_copy.dart';
import '../../../../core/network/error/failures.dart';
import '../../../../core/services/notification_permission_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/quiet_hours.dart';
import '../../domain/entities/reminder_settings.dart';
import '../../domain/entities/reminder_update.dart';
import '../../domain/usecases/get_reminders_use_case.dart';
import '../../domain/usecases/read_cached_reminders_use_case.dart';
import '../../domain/usecases/update_reminders_use_case.dart';
import '../../domain/usecases/watch_reminders_use_case.dart';
import 'reminder_settings_event.dart';
import 'reminder_settings_state.dart';

/// Kode penolakan jam kirim karena jatuh di dalam jam tenang
/// (`docs/api-contract.md` §9).
const String sendHourConflictsQuietHoursCode =
    'REMINDER_SEND_HOUR_CONFLICTS_QUIET_HOURS';

/// Pola "HH:mm" pada pesan penolakan server. Dipakai hanya untuk mengambil
/// dua waktu terdekat yang disebut server; kalimatnya sendiri tidak pernah
/// disusun di aplikasi.
final RegExp _timeOfDayPattern = RegExp(r'\b(?:[01]\d|2[0-3]):[0-5]\d\b');

@injectable
class ReminderSettingsBloc
    extends Bloc<ReminderSettingsEvent, ReminderSettingsState> {
  final GetRemindersUseCase _getReminders;
  final UpdateRemindersUseCase _updateReminders;
  final ReadCachedRemindersUseCase _readCached;
  final WatchRemindersUseCase _watchReminders;

  StreamSubscription<ReminderSettings>? _subscription;

  ReminderSettingsBloc(
    this._getReminders,
    this._updateReminders,
    this._readCached,
    this._watchReminders,
  ) : super(const ReminderSettingsInitial()) {
    on<RemindersLoadRequested>(_onLoad);
    on<ReminderSettingsStreamUpdated>(_onStreamUpdated);
    on<ReminderKindToggled>(_onKindToggled);
    on<SendHourChanged>(_onSendHourChanged);
    on<BehindSendHourChanged>(_onBehindSendHourChanged);
    on<QuietHoursToggled>(_onQuietHoursToggled);
    on<QuietHoursStartChanged>(_onQuietHoursStartChanged);
    on<QuietHoursEndChanged>(_onQuietHoursEndChanged);
    on<ReminderClearFeedback>(_onClearFeedback);

    // Perubahan bisa datang dari luar layar ini — misalnya tombol "matikan"
    // pada notifikasi. Stream-nya diteruskan sebagai event, bukan emit
    // langsung, supaya urutan state tetap ditentukan satu tempat.
    _subscription = _watchReminders().listen(
      (settings) => add(ReminderSettingsStreamUpdated(settings)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }

  Future<void> _onLoad(
    RemindersLoadRequested event,
    Emitter<ReminderSettingsState> emit,
  ) async {
    final cached = _readCached();
    if (cached == null) {
      emit(const ReminderSettingsLoading());
    }

    final permissionGranted = await NotificationPermissionService.isGranted();
    final result = await _getReminders(const NoParams());

    final l10n = await localizationsFor(event.language);
    result.fold(
      (failure) {
        final message = _failureMessage(l10n, failure);
        // Nilai terakhir dari server tetap ditampilkan bila ada: kegagalan
        // menyegarkan bukan alasan mengosongkan layar.
        if (cached != null) {
          emit(
            ReminderSettingsLoaded(
              settings: cached,
              permissionGranted: permissionGranted,
              actionError: message,
            ),
          );
          return;
        }
        emit(ReminderSettingsError(message));
      },
      (settings) => emit(
        ReminderSettingsLoaded(
          settings: settings,
          permissionGranted: permissionGranted,
        ),
      ),
    );
  }

  void _onStreamUpdated(
    ReminderSettingsStreamUpdated event,
    Emitter<ReminderSettingsState> emit,
  ) {
    final current = state;
    if (current is! ReminderSettingsLoaded) return;
    emit(current.copyWith(settings: event.settings, clearFeedback: true));
  }

  Future<void> _onKindToggled(
    ReminderKindToggled event,
    Emitter<ReminderSettingsState> emit,
  ) {
    return _apply(
      emit,
      ReminderUpdate.forKind(event.kind, event.isActive),
      event.language,
    );
  }

  Future<void> _onSendHourChanged(
    SendHourChanged event,
    Emitter<ReminderSettingsState> emit,
  ) {
    return _apply(emit, ReminderUpdate.forSendHour(event.hour), event.language);
  }

  Future<void> _onBehindSendHourChanged(
    BehindSendHourChanged event,
    Emitter<ReminderSettingsState> emit,
  ) {
    return _apply(
      emit,
      ReminderUpdate.forBehindSendHour(event.hour),
      event.language,
    );
  }

  Future<void> _onQuietHoursToggled(
    QuietHoursToggled event,
    Emitter<ReminderSettingsState> emit,
  ) {
    final current = state;
    if (current is! ReminderSettingsLoaded) return Future<void>.value();

    return _apply(
      emit,
      ReminderUpdate.forQuietHours(
        enabled: event.enabled,
        startMinutes: current.quietHours.startMinutes,
        endMinutes: current.quietHours.endMinutes,
      ),
      event.language,
    );
  }

  Future<void> _onQuietHoursStartChanged(
    QuietHoursStartChanged event,
    Emitter<ReminderSettingsState> emit,
  ) {
    final current = state;
    if (current is! ReminderSettingsLoaded) return Future<void>.value();

    return _apply(
      emit,
      ReminderUpdate.forQuietHours(
        enabled: current.quietHours.enabled,
        startMinutes: event.minutes,
        endMinutes: current.quietHours.endMinutes,
      ),
      event.language,
    );
  }

  Future<void> _onQuietHoursEndChanged(
    QuietHoursEndChanged event,
    Emitter<ReminderSettingsState> emit,
  ) {
    final current = state;
    if (current is! ReminderSettingsLoaded) return Future<void>.value();

    return _apply(
      emit,
      ReminderUpdate.forQuietHours(
        enabled: current.quietHours.enabled,
        startMinutes: current.quietHours.startMinutes,
        endMinutes: event.minutes,
      ),
      event.language,
    );
  }

  void _onClearFeedback(
    ReminderClearFeedback event,
    Emitter<ReminderSettingsState> emit,
  ) {
    final current = state;
    if (current is! ReminderSettingsLoaded) return;
    emit(current.copyWith(clearFeedback: true));
  }

  /// Mengirim satu perubahan lalu memakai read model dari response sebagai
  /// keadaan baru. Kegagalan tidak mengosongkan data yang sudah tampil:
  /// nilai sebelumnya dipertahankan, pesannya disimpan untuk ditampilkan.
  Future<void> _apply(
    Emitter<ReminderSettingsState> emit,
    ReminderUpdate update,
    String language,
  ) async {
    final current = state;
    if (current is! ReminderSettingsLoaded) return;

    // Jam kirim harian yang berlaku setelah request ini: nilai sendHour baru
    // bila ikut diubah, selain itu jam yang sedang tampil.
    final effectiveSendHour = update.sendHour ?? current.settings.sendHour;
    final l10n = await localizationsFor(language);
    final validationCode = update.validationErrorCodeFor(effectiveSendHour);
    if (validationCode != null) {
      emit(
        current.copyWith(
          isActionInProgress: false,
          actionError: _validationMessage(
            l10n,
            validationCode,
            effectiveSendHour,
          ),
        ),
      );
      return;
    }

    emit(current.copyWith(isActionInProgress: true, clearFeedback: true));

    final result = await _updateReminders(update);

    result.fold(
      (failure) => emit(
        current.copyWith(
          isActionInProgress: false,
          actionError: failure.code == 'REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED'
              ? null
              : _failureMessage(l10n, failure),
          proRequired: failure.code == 'REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED',
          sendHourSuggestion: _suggestionFrom(
            failure.code,
            failure.message,
            current.settings.quietHours,
          ),
        ),
      ),
      (settings) => emit(
        current.copyWith(
          settings: settings,
          isActionInProgress: false,
          clearFeedback: true,
        ),
      ),
    );
  }

  /// Menyusun penawaran waktu hanya untuk penolakan jam kirim. Dua waktu
  /// terakhir yang disebut pesan server adalah waktu terdekat yang layak —
  /// server menyebut jendela jam tenang lebih dulu, lalu dua pilihannya.
  ///
  /// Nilainya diterjemahkan ke jam bulat karena `sendHour` hanya seteliti itu;
  /// waktu yang jatuh di dalam jam tenang digeser ke jam terdekat yang bisa
  /// dikirim, supaya tombolnya tidak menghasilkan penolakan yang sama.
  SendHourSuggestion? _suggestionFrom(
    String? code,
    String message,
    QuietHours quietHours,
  ) {
    if (code != sendHourConflictsQuietHoursCode) return null;

    final matches = _timeOfDayPattern
        .allMatches(message)
        .map((match) => match.group(0)!)
        .toList();

    final unique = <String>[];
    for (final time in matches) {
      if (!unique.contains(time)) unique.add(time);
    }

    final options = <int>[];
    if (unique.length >= 2) {
      for (final time in unique.sublist(unique.length - 2)) {
        final minutes = _minutesFromTime(time);
        if (minutes == null) continue;
        final hour = quietHours.nearestAllowedSendHour(minutes ~/ 60);
        if (!options.contains(hour)) options.add(hour);
      }
    }

    return SendHourSuggestion(message: message, options: options);
  }

  /// Pesan kegagalan siap tampil: pesan API yang sudah terlokalisasi dipakai
  /// apa adanya, selain itu kode klien dipetakan ke copy ARB.
  String _failureMessage(AppLocalizations l10n, Failure failure) {
    if (failure.message.isNotEmpty) return failure.message;
    return switch (failure.code) {
      'NETWORK_ERROR' => l10n.errorNetwork,
      'CACHE_ERROR' => l10n.errorCache,
      'UNAUTHORIZED' => l10n.errorSessionExpired,
      _ => l10n.errorGeneric,
    };
  }

  /// Pesan untuk penolakan validasi yang diperiksa di klien.
  String _validationMessage(
    AppLocalizations l10n,
    String code,
    int? effectiveSendHour,
  ) {
    return switch (code) {
      'REMINDER_SEND_HOUR_INVALID' => l10n.reminderSendHourInvalid,
      'REMINDER_BEHIND_SEND_HOUR_INVALID' => l10n.reminderBehindSendHourInvalid,
      'REMINDER_BEHIND_SEND_HOUR_TOO_EARLY' => l10n.reminderBehindSendHourMin(
        '${((effectiveSendHour ?? 20) + 2).toString().padLeft(2, '0')}:00',
      ),
      'REMINDER_QUIET_START_INVALID' => l10n.reminderQuietStartInvalid,
      'REMINDER_QUIET_END_INVALID' => l10n.reminderQuietEndInvalid,
      'REMINDER_QUIET_HOURS_SAME' => l10n.reminderQuietHoursSame,
      _ => l10n.errorGeneric,
    };
  }

  int? _minutesFromTime(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }
}

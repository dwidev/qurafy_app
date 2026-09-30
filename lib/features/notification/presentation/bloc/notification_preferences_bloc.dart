import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/notification_update.dart';
import '../../domain/usecases/get_notification_preferences_use_case.dart';
import '../../domain/usecases/update_notification_preferences_use_case.dart';
import 'notification_preferences_event.dart';
import 'notification_preferences_state.dart';

/// Kode penolakan jam kirim karena jatuh di dalam jam tenang
/// (`docs/api-contract.md` §10).
const String notificationSendHourConflictsQuietHoursCode =
    'NOTIFICATION_SEND_HOUR_CONFLICTS_QUIET_HOURS';

/// Pola "HH:mm" pada pesan penolakan server. Dipakai hanya untuk mengambil dua
/// waktu terdekat yang disebut server; kalimatnya sendiri tidak pernah disusun
/// di aplikasi.
final RegExp _timeOfDayPattern = RegExp(r'\b(?:[01]\d|2[0-3]):[0-5]\d\b');

/// Sakelar dan jam kirim mutiara ayat, serta sakelar pencapaian.
///
/// Jam tenang hanya ditampilkan sebagai informasi: ia milik pengaturan
/// pengingat, dan menawarkan pengubahannya di sini akan membuat dua layar
/// mengubah satu nilai yang sama.
@injectable
class NotificationPreferencesBloc
    extends Bloc<NotificationPreferencesEvent, NotificationPreferencesState> {
  final GetNotificationPreferencesUseCase _getPreferences;
  final UpdateNotificationPreferencesUseCase _updatePreferences;

  NotificationPreferencesBloc(this._getPreferences, this._updatePreferences)
    : super(const NotificationPreferencesInitial()) {
    on<NotificationPreferencesLoadRequested>(_onLoad);
    on<HikmahEnabledToggled>(_onHikmahEnabledToggled);
    on<PencapaianEnabledToggled>(_onPencapaianEnabledToggled);
    on<HikmahSendHourChanged>(_onHikmahSendHourChanged);
    on<NotificationPreferencesClearFeedback>(_onClearFeedback);
  }

  Future<void> _onLoad(
    NotificationPreferencesLoadRequested event,
    Emitter<NotificationPreferencesState> emit,
  ) async {
    emit(const NotificationPreferencesLoading());

    final result = await _getPreferences(const NoParams());

    result.fold(
      (failure) => emit(NotificationPreferencesError(failure.message)),
      (preferences) =>
          emit(NotificationPreferencesLoaded(preferences: preferences)),
    );
  }

  Future<void> _onHikmahEnabledToggled(
    HikmahEnabledToggled event,
    Emitter<NotificationPreferencesState> emit,
  ) {
    return _apply(emit, NotificationUpdate.forHikmahEnabled(event.isEnabled));
  }

  Future<void> _onPencapaianEnabledToggled(
    PencapaianEnabledToggled event,
    Emitter<NotificationPreferencesState> emit,
  ) {
    return _apply(
      emit,
      NotificationUpdate.forPencapaianEnabled(event.isEnabled),
    );
  }

  Future<void> _onHikmahSendHourChanged(
    HikmahSendHourChanged event,
    Emitter<NotificationPreferencesState> emit,
  ) {
    return _apply(emit, NotificationUpdate.forHikmahSendHour(event.hour));
  }

  void _onClearFeedback(
    NotificationPreferencesClearFeedback event,
    Emitter<NotificationPreferencesState> emit,
  ) {
    final current = state;
    if (current is! NotificationPreferencesLoaded) return;
    emit(current.copyWith(clearFeedback: true));
  }

  /// Mengirim satu perubahan lalu memakai read model dari response sebagai
  /// keadaan baru. Kegagalan tidak mengosongkan data yang sudah tampil: nilai
  /// sebelumnya dipertahankan, pesannya disimpan untuk ditampilkan.
  Future<void> _apply(
    Emitter<NotificationPreferencesState> emit,
    NotificationUpdate update,
  ) async {
    final current = state;
    if (current is! NotificationPreferencesLoaded) return;

    final validationError = update.validationError;
    if (validationError != null) {
      emit(
        current.copyWith(
          isActionInProgress: false,
          actionError: validationError,
        ),
      );
      return;
    }

    emit(current.copyWith(isActionInProgress: true, clearFeedback: true));

    final result = await _updatePreferences(update);

    result.fold(
      (failure) => emit(
        current.copyWith(
          isActionInProgress: false,
          actionError: failure.message,
          sendHourSuggestion: _suggestionFrom(failure.code, failure.message),
        ),
      ),
      (preferences) => emit(
        current.copyWith(
          preferences: preferences,
          isActionInProgress: false,
          clearFeedback: true,
        ),
      ),
    );
  }

  /// Menyusun penawaran waktu hanya untuk penolakan jam kirim.
  ///
  /// Pesan server menyebut jendela jam tenang lebih dulu, lalu dua waktu yang
  /// bisa dipakai — jadi dua waktu terakhir yang disebut itulah pilihannya.
  /// Nilainya sudah jam yang sah menurut server, sehingga tidak dihitung ulang
  /// di sini.
  NotificationSendHourSuggestion? _suggestionFrom(
    String? code,
    String message,
  ) {
    if (code != notificationSendHourConflictsQuietHoursCode) return null;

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
        final hour = int.tryParse(time.split(':').first);
        if (hour == null || options.contains(hour)) continue;
        options.add(hour);
      }
    }

    return NotificationSendHourSuggestion(message: message, options: options);
  }
}

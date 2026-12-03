import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/notification_update.dart';
import '../../domain/usecases/get_notification_preferences_use_case.dart';
import '../../domain/usecases/update_notification_preferences_use_case.dart';
import 'notification_preferences_event.dart';
import 'notification_preferences_state.dart';

/// Sakelar mutiara ayat dan pencapaian.
///
/// Jam kirim mutiara ayat tetap sama untuk semua pengguna, jadi tidak ada lagi
/// pemilih jam di sini. Jam tenang hanya ditampilkan sebagai informasi: ia
/// milik pengaturan pengingat, dan menawarkan pengubahannya di sini akan
/// membuat dua layar mengubah satu nilai yang sama.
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
    on<GroupEnabledToggled>(_onGroupEnabledToggled);
    on<NotificationPreferencesClearFeedback>(_onClearFeedback);
  }

  Future<void> _onLoad(
    NotificationPreferencesLoadRequested event,
    Emitter<NotificationPreferencesState> emit,
  ) async {
    emit(const NotificationPreferencesLoading());

    final result = await _getPreferences(const NoParams());

    result.fold(
      (failure) => emit(
        NotificationPreferencesError(failure.message, code: failure.code),
      ),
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

  Future<void> _onGroupEnabledToggled(
    GroupEnabledToggled event,
    Emitter<NotificationPreferencesState> emit,
  ) {
    return _apply(emit, NotificationUpdate.forGroupEnabled(event.isEnabled));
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

    emit(current.copyWith(isActionInProgress: true, clearFeedback: true));

    final result = await _updatePreferences(update);

    result.fold(
      (failure) => emit(
        current.copyWith(
          isActionInProgress: false,
          actionError: failure.message,
          actionErrorCode: failure.code,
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
}

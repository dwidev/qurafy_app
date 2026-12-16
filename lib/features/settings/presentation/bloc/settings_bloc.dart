import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../haid/domain/haid_preview_store.dart';
import '../../../onboarding/domain/onboarding_profile_store.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/usecases/get_settings_use_case.dart';
import '../../domain/usecases/update_settings_use_case.dart';
import 'settings_event.dart';
import 'settings_state.dart';

@injectable
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final GetSettingsUseCase _getSettings;
  final UpdateSettingsUseCase _updateSettings;

  /// Preferensi tamu, terpisah dari preferensi server user login.
  UserSettings _guestSettings = const UserSettings();

  SettingsBloc(this._getSettings, this._updateSettings)
    : super(const SettingsInitial()) {
    on<LoadSettingsEvent>(_onLoadSettings);
    on<UseGuestSettingsEvent>(_onUseGuestSettings);
    on<UpdateSettingsEvent>(_onUpdateSettings);
  }

  void _onUseGuestSettings(
    UseGuestSettingsEvent event,
    Emitter<SettingsState> emit,
  ) {
    emit(SettingsLoaded(_guestSettings));
  }

  Future<void> _onLoadSettings(
    LoadSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    final result = await _getSettings(const NoParams());
    result.fold((failure) => emit(SettingsError(failure.message)), (settings) {
      _applyLocal(settings);
      emit(SettingsLoaded(settings));
    });
  }

  /// Menyebarkan gender dan preferensi haid ke pembaca lokal agar penjadwal
  /// salat dan pengingat habit tidak perlu bergantung pada state bloc.
  void _applyLocal(UserSettings settings) {
    final minutes = settings.dailyTargetMinutes;
    if (minutes != null || settings.gender != null) {
      unawaited(
        OnboardingProfileStore.updateLocal(
          gender: settings.gender,
          dailyTargetMinutes:
              minutes ?? OnboardingProfileStore.dailyTargetMinutes,
        ),
      );
    }
    HaidPreviewStore.instance
      // Tracker haid hanya untuk pengguna perempuan. Gender null/laki-laki
      // memaksa mati walau server mengirim nilai lama `true`.
      ..setHaidEnabled(settings.gender == 'female' && settings.haidEnabled)
      ..setQuranNoticeEnabled(settings.haidQuranNotice);
  }

  Future<void> _onUpdateSettings(
    UpdateSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    if (!event.persist) {
      _guestSettings = event.settings;
      emit(SettingsLoaded(_guestSettings));
      return;
    }

    final previous = state is SettingsLoaded
        ? (state as SettingsLoaded).settings
        : const UserSettings();
    emit(SettingsLoaded(event.settings));
    final result = await _updateSettings(event.settings);
    result.fold(
      (failure) => emit(
        SettingsLoaded(
          previous,
          saveError: failure.message,
          failedSettings: event.settings,
        ),
      ),
      (_) {
        _applyLocal(event.settings);
        emit(SettingsLoaded(event.settings));
      },
    );
  }
}

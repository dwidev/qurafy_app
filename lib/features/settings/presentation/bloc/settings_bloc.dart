import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/usecases/get_settings_use_case.dart';
import '../../domain/usecases/update_settings_use_case.dart';
import '../cubit/user_profile_cubit.dart';
import 'settings_event.dart';
import 'settings_state.dart';

@injectable
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final GetSettingsUseCase _getSettings;
  final UpdateSettingsUseCase _updateSettings;

  /// Preferensi tamu, terpisah dari preferensi server user login.
  UserSettings _guestSettings = const UserSettings();

  /// Generasi load: respons GET lama tidak boleh menimpa guest/akun baru.
  int _loadGeneration = 0;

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
    _loadGeneration++;
    emit(SettingsLoaded(_guestSettings));
  }

  Future<void> _onLoadSettings(
    LoadSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final generation = ++_loadGeneration;
    emit(const SettingsLoading());
    final result = await _getSettings(const NoParams());
    if (isClosed || generation != _loadGeneration) return;
    result.fold((failure) => emit(SettingsError(failure.message)), (settings) {
      _applyLocal(settings);
      emit(SettingsLoaded(settings));
    });
  }

  /// Menyebarkan profil ringkas ke cubit lintas fitur agar penjadwal salat dan
  /// pengingat habit tidak perlu bergantung pada state bloc.
  void _applyLocal(UserSettings settings) {
    if (getIt.isRegistered<UserProfileCubit>()) {
      getIt<UserProfileCubit>().applyFromSettings(settings);
    }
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

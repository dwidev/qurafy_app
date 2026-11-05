import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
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
    result.fold(
      (failure) => emit(const SettingsLoaded(UserSettings())),
      (settings) => emit(SettingsLoaded(settings)),
    );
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

    emit(SettingsLoaded(event.settings));
    await _updateSettings(event.settings);
  }
}

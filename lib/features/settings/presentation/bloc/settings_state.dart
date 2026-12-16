import 'package:equatable/equatable.dart';

import '../../domain/entities/user_settings.dart';

abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

class SettingsInitial extends SettingsState {
  const SettingsInitial();
}

class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

class SettingsLoaded extends SettingsState {
  final UserSettings settings;

  /// Pesan gagal saat menyimpan. `null` bila semua tersimpan.
  final String? saveError;

  /// Nilai yang gagal disimpan; dipakai tombol "Coba lagi".
  final UserSettings? failedSettings;

  const SettingsLoaded(this.settings, {this.saveError, this.failedSettings});

  @override
  List<Object?> get props => [settings, saveError, failedSettings];
}

class SettingsError extends SettingsState {
  final String message;

  const SettingsError(this.message);

  @override
  List<Object?> get props => [message];
}

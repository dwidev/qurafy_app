import 'package:equatable/equatable.dart';

import '../../domain/entities/user_settings.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

class LoadSettingsEvent extends SettingsEvent {
  const LoadSettingsEvent();
}

/// Mengembalikan preferensi tamu yang tersimpan di memori (dipakai setelah
/// logout, supaya preferensi user login tidak bocor ke sesi tamu).
class UseGuestSettingsEvent extends SettingsEvent {
  const UseGuestSettingsEvent();
}

class UpdateSettingsEvent extends SettingsEvent {
  final UserSettings settings;

  /// `false` menyimpan perubahan hanya di state (sesi tamu), tanpa memanggil
  /// API. Default `true` supaya alur user login tidak berubah.
  final bool persist;

  const UpdateSettingsEvent(this.settings, {this.persist = true});

  @override
  List<Object?> get props => [settings, persist];
}

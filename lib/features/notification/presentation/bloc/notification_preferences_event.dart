import 'package:equatable/equatable.dart';

abstract class NotificationPreferencesEvent extends Equatable {
  const NotificationPreferencesEvent();

  @override
  List<Object?> get props => [];
}

class NotificationPreferencesLoadRequested
    extends NotificationPreferencesEvent {
  const NotificationPreferencesLoadRequested();
}

class HikmahEnabledToggled extends NotificationPreferencesEvent {
  final bool isEnabled;

  const HikmahEnabledToggled(this.isEnabled);

  @override
  List<Object?> get props => [isEnabled];
}

class PencapaianEnabledToggled extends NotificationPreferencesEvent {
  final bool isEnabled;

  const PencapaianEnabledToggled(this.isEnabled);

  @override
  List<Object?> get props => [isEnabled];
}

class HikmahSendHourChanged extends NotificationPreferencesEvent {
  /// Jam kirim 0–23.
  final int hour;

  const HikmahSendHourChanged(this.hour);

  @override
  List<Object?> get props => [hour];
}

/// Membuang pesan kegagalan dan penawaran jam setelah ditampilkan, supaya
/// pesan yang sama tidak muncul lagi saat state berikutnya dibangun.
class NotificationPreferencesClearFeedback
    extends NotificationPreferencesEvent {
  const NotificationPreferencesClearFeedback();
}

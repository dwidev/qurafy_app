import 'package:equatable/equatable.dart';

import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_settings.dart';

abstract class ReminderSettingsEvent extends Equatable {
  const ReminderSettingsEvent();

  @override
  List<Object?> get props => [];
}

class RemindersLoadRequested extends ReminderSettingsEvent {
  const RemindersLoadRequested({required this.language});

  final String language;
}

/// Preferensi berubah di luar layar ini — misalnya karena tombol "matikan"
/// pada notifikasi. Diteruskan sebagai event supaya urutan state tetap
/// ditentukan satu tempat.
class ReminderSettingsStreamUpdated extends ReminderSettingsEvent {
  final ReminderSettings settings;

  const ReminderSettingsStreamUpdated(this.settings);

  @override
  List<Object?> get props => [settings];
}

class ReminderKindToggled extends ReminderSettingsEvent {
  final ReminderKind kind;
  final bool isActive;
  final String language;

  const ReminderKindToggled({
    required this.kind,
    required this.isActive,
    required this.language,
  });

  @override
  List<Object?> get props => [kind, isActive];
}

class SendHourChanged extends ReminderSettingsEvent {
  /// Jam kirim 0–23.
  final int hour;
  final String language;

  const SendHourChanged(this.hour, {required this.language});

  @override
  List<Object?> get props => [hour];
}

/// Mengubah jam kirim khusus pengingat `behind` (jaring pengaman). Hanya Pro;
/// jam wajib minimal `sendHour + 2` dan maksimal 23.
class BehindSendHourChanged extends ReminderSettingsEvent {
  final int hour;
  final String language;

  const BehindSendHourChanged(this.hour, {required this.language});

  @override
  List<Object?> get props => [hour];
}

class QuietHoursToggled extends ReminderSettingsEvent {
  final bool enabled;
  final String language;

  const QuietHoursToggled(this.enabled, {required this.language});

  @override
  List<Object?> get props => [enabled];
}

class QuietHoursStartChanged extends ReminderSettingsEvent {
  /// Menit sejak tengah malam, 0–1439.
  final int minutes;
  final String language;

  const QuietHoursStartChanged(this.minutes, {required this.language});

  @override
  List<Object?> get props => [minutes];
}

class QuietHoursEndChanged extends ReminderSettingsEvent {
  /// Menit sejak tengah malam, 0–1439.
  final int minutes;
  final String language;

  const QuietHoursEndChanged(this.minutes, {required this.language});

  @override
  List<Object?> get props => [minutes];
}

/// Membuang pesan kegagalan dan penawaran jam setelah ditampilkan, supaya
/// pesan yang sama tidak muncul lagi saat state berikutnya dibangun.
class ReminderClearFeedback extends ReminderSettingsEvent {
  const ReminderClearFeedback();
}

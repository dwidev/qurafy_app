import 'package:equatable/equatable.dart';

/// Jam pengingat habit dalam bentuk wall-clock `HH:mm` tanpa tanggal dan zona.
///
/// Disimpan sebagai jam lokal karena alarm mengikuti zona perangkat saat
/// dijadwalkan. Tidak ada `DateTime` di sini: tidak ada tanggal yang perlu
/// diwakili (`docs/habit-reminder.md` §3).
class HabitReminderTime extends Equatable {
  final int hour;
  final int minute;

  const HabitReminderTime({required this.hour, required this.minute});

  static final _pattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  /// Parse `HH:mm` 24 jam. `null` bila format tidak dikenal.
  static HabitReminderTime? tryParse(String? value) {
    if (value == null) return null;
    final match = _pattern.firstMatch(value);
    if (match == null) return null;
    return HabitReminderTime(
      hour: int.parse(match.group(1)!),
      minute: int.parse(match.group(2)!),
    );
  }

  String get label =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [hour, minute];
}

/// Konfigurasi pengingat harian satu habit.
///
/// [time] tetap disimpan walau [enabled] `false` supaya pengguna tidak
/// kehilangan jam saat mematikan lalu menyalakan lagi.
class HabitReminder extends Equatable {
  static const String payloadType = 'habit_reminder';

  final bool enabled;
  final HabitReminderTime time;

  const HabitReminder({required this.enabled, required this.time});

  const HabitReminder.defaultTime()
    : enabled = false,
      time = const HabitReminderTime(hour: 5, minute: 0);

  HabitReminder copyWith({bool? enabled, HabitReminderTime? time}) =>
      HabitReminder(enabled: enabled ?? this.enabled, time: time ?? this.time);

  @override
  List<Object?> get props => [enabled, time];
}

/// Kemunculan berikutnya untuk alarm habit.
///
/// Hari ini dilewati bila alarm sudah lewat atau habit sudah selesai hari itu
/// (`docs/habit-reminder.md` §5.4). Menambah hari memakai komponen tanggal,
/// bukan `Duration`, supaya pergantian DST tetap mendarat di jam dinding yang
/// sama.
DateTime nextHabitReminderOccurrence({
  required HabitReminderTime time,
  required DateTime now,
  required bool doneToday,
}) {
  final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  if (!doneToday && today.isAfter(now)) return today;
  return DateTime(now.year, now.month, now.day + 1, time.hour, time.minute);
}

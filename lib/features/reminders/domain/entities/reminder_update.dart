import 'package:equatable/equatable.dart';

import 'reminder_kind.dart';

/// Perubahan yang diminta pengguna pada `PATCH /reminders`.
///
/// Semua field opsional: `null` berarti "jangan diubah", sesuai kontrak §4.2.
/// Objek ini satu-satunya bentuk yang boleh dikirim ke server, sehingga
/// "field yang tidak sengaja terkirim" tidak mungkin terjadi.
///
/// [validationError] hanya menjaga aturan yang bisa diperiksa tanpa server:
/// rentang jam, rentang menit, dan larangan awal sama dengan akhir saat jam
/// tenang aktif. Batas lain — lebar jam tenang minimal 240 menit bebas, batas
/// paket, dan bentrok jam kirim dengan jam tenang — tetap milik server, dan
/// pesan penolakannya ditampilkan apa adanya dari response.
class ReminderUpdate extends Equatable {
  final int? sendHour;
  final String? timezone;
  final bool? quietHoursEnabled;
  final int? quietHoursStartMinutes;
  final int? quietHoursEndMinutes;
  final bool? remindDuringPause;

  /// Jenis yang dinyalakan atau dipadamkan pada request ini.
  final Map<ReminderKind, bool>? kinds;

  const ReminderUpdate({
    this.sendHour,
    this.timezone,
    this.quietHoursEnabled,
    this.quietHoursStartMinutes,
    this.quietHoursEndMinutes,
    this.remindDuringPause,
    this.kinds,
  });

  factory ReminderUpdate.forKind(ReminderKind kind, bool isActive) {
    return ReminderUpdate(kinds: {kind: isActive});
  }

  factory ReminderUpdate.forSendHour(int hour) {
    return ReminderUpdate(sendHour: hour);
  }

  factory ReminderUpdate.forRemindDuringPause(bool value) {
    return ReminderUpdate(remindDuringPause: value);
  }

  /// Mengubah jam tenang. [startMinutes] dan [endMinutes] hanya ikut terkirim
  /// bila diberikan; saat [enabled] false keduanya diabaikan server.
  factory ReminderUpdate.forQuietHours({
    required bool enabled,
    int? startMinutes,
    int? endMinutes,
  }) {
    return ReminderUpdate(
      quietHoursEnabled: enabled,
      quietHoursStartMinutes: startMinutes,
      quietHoursEndMinutes: endMinutes,
    );
  }

  bool get isEmpty =>
      sendHour == null &&
      timezone == null &&
      quietHoursEnabled == null &&
      quietHoursStartMinutes == null &&
      quietHoursEndMinutes == null &&
      remindDuringPause == null &&
      (kinds == null || kinds!.isEmpty);

  /// Alasan penolakan menurut aturan yang bisa diperiksa di klien, atau null
  /// bila request ini layak dikirim.
  String? get validationError {
    final hour = sendHour;
    if (hour != null && (hour < 0 || hour > 23)) {
      return 'Jam kirim harus antara 0 dan 23.';
    }

    final start = quietHoursStartMinutes;
    if (start != null && (start < 0 || start > 1439)) {
      return 'Jam mulai jam tenang tidak valid.';
    }

    final end = quietHoursEndMinutes;
    if (end != null && (end < 0 || end > 1439)) {
      return 'Jam selesai jam tenang tidak valid.';
    }

    if (quietHoursEnabled == true &&
        start != null &&
        end != null &&
        start == end) {
      return 'Jam mulai dan jam selesai tidak boleh sama.';
    }

    return null;
  }

  @override
  List<Object?> get props => [
    sendHour,
    timezone,
    quietHoursEnabled,
    quietHoursStartMinutes,
    quietHoursEndMinutes,
    remindDuringPause,
    kinds == null
        ? null
        : (kinds!.entries.map((e) => '${e.key.wireValue}:${e.value}').toList()
                ..sort())
              .join(','),
  ];
}

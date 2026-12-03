import 'package:equatable/equatable.dart';

import 'reminder_kind.dart';

/// Perubahan yang diminta pengguna pada `PATCH /reminders`.
///
/// Semua field opsional: `null` berarti "jangan diubah", sesuai kontrak §4.2.
/// Objek ini satu-satunya bentuk yang boleh dikirim ke server, sehingga
/// "field yang tidak sengaja terkirim" tidak mungkin terjadi.
///
/// [validationErrorCodeFor] hanya menjaga aturan yang bisa diperiksa tanpa server:
/// rentang jam (termasuk aturan behind minimal `sendHour + 2` dan maksimal 23),
/// rentang menit, dan larangan awal sama dengan akhir saat jam tenang aktif.
/// Batas lain — lebar jam tenang minimal 240 menit bebas, batas paket, dan
/// bentrok jam kirim dengan jam tenang — tetap milik server, dan pesan
/// penolakannya ditampilkan apa adanya dari response.
class ReminderUpdate extends Equatable {
  final int? sendHour;
  final int? behindSendHour;
  final String? timezone;
  final bool? quietHoursEnabled;
  final int? quietHoursStartMinutes;
  final int? quietHoursEndMinutes;

  /// Jenis yang dinyalakan atau dipadamkan pada request ini.
  final Map<ReminderKind, bool>? kinds;

  const ReminderUpdate({
    this.sendHour,
    this.behindSendHour,
    this.timezone,
    this.quietHoursEnabled,
    this.quietHoursStartMinutes,
    this.quietHoursEndMinutes,
    this.kinds,
  });

  factory ReminderUpdate.forKind(ReminderKind kind, bool isActive) {
    return ReminderUpdate(kinds: {kind: isActive});
  }

  factory ReminderUpdate.forSendHour(int hour) {
    return ReminderUpdate(sendHour: hour);
  }

  /// Mengubah jam kirim khusus pengingat `behind`.
  factory ReminderUpdate.forBehindSendHour(int hour) {
    return ReminderUpdate(behindSendHour: hour);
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
      behindSendHour == null &&
      timezone == null &&
      quietHoursEnabled == null &&
      quietHoursStartMinutes == null &&
      quietHoursEndMinutes == null &&
      (kinds == null || kinds!.isEmpty);

  /// Kode penolakan menurut aturan yang bisa diperiksa di klien, atau null
  /// bila request ini layak dikirim.
  ///
  /// [effectiveSendHour] adalah jam kirim harian yang berlaku setelah request
  /// ini (nilai [sendHour] baru bila ikut berubah, selain itu jam yang sedang
  /// berlaku). Dipakai untuk memvalidasi [behindSendHour]: jam behind wajib
  /// minimal `sendHour + 2` dan tidak lebih dari 23.
  String? validationErrorCodeFor(int? effectiveSendHour) {
    final hour = sendHour;
    if (hour != null && (hour < 0 || hour > 23)) {
      return 'REMINDER_SEND_HOUR_INVALID';
    }

    final behindHour = behindSendHour;
    if (behindHour != null) {
      if (behindHour < 0 || behindHour > 23) {
        return 'REMINDER_BEHIND_SEND_HOUR_INVALID';
      }
      final base = effectiveSendHour ?? 20;
      if (behindHour < base + 2) {
        return 'REMINDER_BEHIND_SEND_HOUR_TOO_EARLY';
      }
    }

    final start = quietHoursStartMinutes;
    if (start != null && (start < 0 || start > 1439)) {
      return 'REMINDER_QUIET_START_INVALID';
    }

    final end = quietHoursEndMinutes;
    if (end != null && (end < 0 || end > 1439)) {
      return 'REMINDER_QUIET_END_INVALID';
    }

    if (quietHoursEnabled == true &&
        start != null &&
        end != null &&
        start == end) {
      return 'REMINDER_QUIET_HOURS_SAME';
    }

    return null;
  }

  @override
  List<Object?> get props => [
    sendHour,
    behindSendHour,
    timezone,
    quietHoursEnabled,
    quietHoursStartMinutes,
    quietHoursEndMinutes,
    kinds == null
        ? null
        : (kinds!.entries.map((e) => '${e.key.wireValue}:${e.value}').toList()
                ..sort())
              .join(','),
  ];
}

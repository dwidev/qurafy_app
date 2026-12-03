import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Pembantu waktu untuk layar pengingat.
///
/// Server mengirim jam tenang sebagai menit sejak tengah malam dan jam kirim
/// sebagai bilangan bulat 0–23; UI bekerja dengan `TimeOfDay`. Konversinya
/// dikumpulkan di sini supaya tidak ada dua versi yang berbeda di tiap widget.
class ReminderTime {
  const ReminderTime._();

  static const int minutesPerDay = 1440;

  /// "HH:mm" dari menit sejak tengah malam.
  static String formatMinutes(int minutes) {
    final normalized = minutes % minutesPerDay;
    final hour = (normalized ~/ 60).toString().padLeft(2, '0');
    final minute = (normalized % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static TimeOfDay timeOfDayFromMinutes(int minutes) {
    final normalized = minutes % minutesPerDay;
    return TimeOfDay(hour: normalized ~/ 60, minute: normalized % 60);
  }

  static int minutesFromTimeOfDay(TimeOfDay time) =>
      time.hour * 60 + time.minute;

  /// Jam kirim dalam "HH:mm", dipakai saat pergeseran jam tenang belum
  /// diketahui (mis. sebelum server menjawab).
  static String formatSendHour(int sendHour) {
    final hour = sendHour.clamp(0, 23).toString().padLeft(2, '0');
    return '$hour:00';
  }

  /// Jadwal berikutnya dalam waktu lokal. `null` berarti tidak ada jadwal
  /// berikutnya, dan itu bukan kesalahan.
  static String? formatNextSendAt(DateTime? nextSendAt, {String? locale}) {
    if (nextSendAt == null) return null;
    return DateFormat(
      'EEEE, d MMM • HH:mm',
      locale ?? 'id_ID',
    ).format(nextSendAt.toLocal());
  }
}

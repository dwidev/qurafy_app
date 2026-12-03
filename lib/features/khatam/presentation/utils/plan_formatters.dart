/// Formatter & konstanta bersama untuk layar-layar rencana khatam.
///
/// Sebelumnya daftar nama bulan disalin di 4 berkas dan preset durasi di 3
/// berkas; keduanya disatukan di sini supaya ejaan dan nilainya tidak lagi
/// berbeda antar layar ("Agt" vs "Agu" pernah muncul bersamaan).
library;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/pause_reason.dart';

/// Preset durasi rencana yang ditawarkan sebagai chip di layar buat/ubah target.
const List<int> planDurationPresets = [30, 60, 90, 180];

/// Nama bulan penuh mengikuti locale Intl aktif.
String indoMonthName(int month) =>
    DateFormat('MMMM').format(DateTime(2000, month));

/// Nama bulan singkat mengikuti locale Intl aktif.
String indoMonthShort(int month) =>
    DateFormat('MMM').format(DateTime(2000, month));

/// Tanggal panjang mengikuti locale Intl aktif, mis. `6 September 2026`.
String formatLongDate(DateTime dt) => DateFormat('d MMMM yyyy').format(dt);

/// Tanggal singkat mengikuti locale Intl aktif, mis. `6 Sep 2026`.
String formatShortDate(DateTime dt) => DateFormat('d MMM yyyy').format(dt);

/// `2026-09-06` — format yang dipakai body request API.
String formatIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Jumlah hari inklusif antara [start] dan [end].
///
/// Rencana 6 Sep → 6 Okt dihitung 31 hari, bukan 30: hari mulai dan hari
/// selesai dua-duanya hari membaca. Perhitungan lama (`add(Duration(days: 29))`)
/// membuat rentang 30 hari terlihat sebagai 29.
int inclusiveDayCount(DateTime start, DateTime end) {
  final a = DateTime(start.year, start.month, start.day);
  final b = DateTime(end.year, end.month, end.day);
  return b.difference(a).inDays + 1;
}

/// Tanggal target dari [start] untuk rencana berdurasi [days] hari.
DateTime targetDateForDays(DateTime start, int days) =>
    DateTime(start.year, start.month, start.day).add(Duration(days: days - 1));

bool isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime todayDate() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// Format tanggal panjang sesuai locale aktif, mis. `6 September 2026`.
String formatLocalizedLongDate(BuildContext context, DateTime dt) => DateFormat(
  'd MMMM yyyy',
  Localizations.localeOf(context).toString(),
).format(dt);

/// Format tanggal pendek sesuai locale aktif, mis. `6 Sep 2026`.
String formatLocalizedShortDate(BuildContext context, DateTime dt) =>
    DateFormat(
      'd MMM yyyy',
      Localizations.localeOf(context).toString(),
    ).format(dt);

/// Format tanggal tanpa tahun sesuai locale aktif, mis. `6 Sep`.
String formatLocalizedDayMonth(BuildContext context, DateTime dt) =>
    DateFormat('d MMM', Localizations.localeOf(context).toString()).format(dt);

/// Nama bulan singkat sesuai locale aktif, mis. `Sep`.
String formatLocalizedMonthShort(BuildContext context, DateTime dt) =>
    DateFormat('MMM', Localizations.localeOf(context).toString()).format(dt);

/// Bulan dan tahun sesuai locale aktif, mis. `Sep 2026`.
String formatLocalizedMonthYear(BuildContext context, DateTime dt) =>
    DateFormat(
      'MMM yyyy',
      Localizations.localeOf(context).toString(),
    ).format(dt);

/// Label alasan jeda terlokalisasi untuk [PauseReason].
String localizedPauseReason(BuildContext context, PauseReason reason) {
  final l10n = context.l10n;
  return switch (reason) {
    PauseReason.sick => l10n.khatamPauseReasonSick,
    PauseReason.travel => l10n.khatamPauseReasonTravel,
    PauseReason.work => l10n.khatamPauseReasonWork,
    PauseReason.menstruation => l10n.khatamPauseReasonMenstruation,
    PauseReason.family => l10n.khatamPauseReasonFamily,
    PauseReason.rest => l10n.khatamPauseReasonRest,
    PauseReason.other => l10n.khatamPauseReasonOther,
    PauseReason.postpartum => l10n.khatamPauseReasonPostpartum,
  };
}

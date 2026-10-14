import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../analytics/presentation/widgets/reading_bar_chart.dart';
import '../../domain/entities/khatam_group_analytics.dart';

/// Kartu **aktivitas membaca mingguan grup** — menit baca grup per hari
/// **Senin–Minggu** untuk **satu minggu** (minggu terkini), persis tata letak
/// kartu personal "AKTIVITAS MEMBACA MINGGU INI".
///
/// Kartu ini versi **grup** dari kartu personal dan memakai widget dasar yang
/// sama ([ReadingBarChart]) dalam mode `groupOnly`, jadi tinggi bar, lebar,
/// label `Nm`, "Menit / Hari", dan label hari seragam. Yang berbeda dari
/// personal:
///  - **Tanpa lapisan pribadi** — hanya menit grup.
///  - **Tanpa legenda** Pribadi/Grup.
///  - **Tanpa garis target** — kartu grup tidak menetapkan target harian.
///  - **Ada baris total** menit minggu ini ("45 menit dibaca bersama").
///
/// Minggu yang digambar dipilih lewat [weekIndex] (0 = minggu paling lama,
/// bawaan = minggu terkini). Navigasi minggu (panah ‹ ›) berada **di luar**
/// kartu, pada baris judul halaman.
///
/// Sumber menit: [KhatamGroupAnalytics.activityMinutesWeeks]. Bila belum ada
/// data, ditampilkan pesan jujur, bukan kartu kosong.
class GroupWeeklyActivityCard extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  /// Indeks minggu yang digambar. Bawaan `-1` = minggu terkini (terakhir).
  /// Nilai di luar rentang dijepit ke minggu terdekat.
  final int weekIndex;

  const GroupWeeklyActivityCard({
    super.key,
    required this.analytics,
    this.weekIndex = -1,
  });

  /// Label hari singkat dari tanggal (Senin = 1 → 'Sen').
  static const List<String> _dayLabels = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final weeks = analytics.activityMinutesWeeks;

    if (weeks.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
        ),
        child: Text(
          'Belum ada catatan menit membaca.',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
      );
    }

    // Satu minggu saja — Senin sampai Minggu, 7 batang, persis seperti kartu
    // personal. Indeks dijepit ke rentang yang tersedia.
    final index = weekIndex < 0
        ? weeks.length - 1
        : weekIndex.clamp(0, weeks.length - 1);
    final week = weeks[index];

    // Titik grafik: hari + menit grup. `minutesRead` (pribadi) sengaja 0 karena
    // batang dirender dengan `groupOnly`.
    final points = [
      for (final day in week.days)
        DailyReadingPoint(
          dayLabel: _dayLabels[day.date.weekday - 1],
          minutesRead: 0,
          isToday: _isToday(day.date),
          isTargetMet: false,
        ),
    ];
    final groupMinutes = [for (final day in week.days) day.groupMinutes];
    final total = week.totalMinutes;

    return ReadingBarChart(
      points: points,
      groupMinutes: groupMinutes,
      groupOnly: true,
      // Judul "AKTIVITAS MINGGUAN" dipasang di luar kartu (di _SectionTitle
      // halaman), jadi kartu hanya menampilkan "Menit / Hari".
      title: '',
      totalMinutes: total,
      totalLabel: 'menit dibaca bersama',
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

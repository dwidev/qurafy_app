import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../analytics/presentation/widgets/reading_bar_chart.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/weekly_activity_group.dart';

/// Kartu **aktivitas membaca mingguan grup** — menit baca grup per hari
/// **Senin–Minggu** untuk **pekan berjalan**, persis tata letak kartu personal
/// "AKTIVITAS MEMBACA MINGGU INI".
///
/// Kartu ini versi **grup** dari kartu personal dan memakai widget dasar yang
/// sama ([ReadingBarChart]) dalam mode `groupOnly`, jadi tinggi bar, lebar,
/// label `Nm`, "Menit / Hari", dan label hari seragam. Yang berbeda dari
/// personal:
///  - **Tanpa lapisan pribadi** — hanya menit grup.
///  - **Tanpa legenda** Pribadi/Grup.
///  - **Tanpa garis target** — kartu grup tidak menetapkan target harian.
///  - **Ada baris total** menit minggu ini.
///
/// Sumber menit: [KhatamGroupAnalytics.weeklyActivity] (§3.20.14
/// `WeeklyActivityGroup`). Bila server belum mengirimnya (`null`), ditampilkan
/// pesan jujur, bukan kartu kosong.
class GroupWeeklyActivityCard extends StatelessWidget {
  final KhatamWeeklyActivityGroup activity;

  const GroupWeeklyActivityCard({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bars = activity.bars;

    if (bars.isEmpty) {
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

    // Titik grafik: hari + menit grup. `minutesRead` (pribadi) sengaja 0 karena
    // batang dirender dengan `groupOnly`.
    final points = [
      for (final bar in bars)
        DailyReadingPoint(
          dayLabel: bar.day,
          minutesRead: 0,
          isToday: bar.isToday,
          isTargetMet: false,
        ),
    ];
    final groupMinutes = [for (final bar in bars) bar.duration.minutes];
    final total = activity.totalDuration.minutes;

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
}

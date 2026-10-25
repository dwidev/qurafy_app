import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../analytics/presentation/widgets/reading_bar_chart.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/weekly_activity_group.dart';

/// Kartu **aktivitas membaca mingguan grup** — menit baca grup per hari
/// **Senin–Minggu** untuk **pekan berjalan**, persis tata letak kartu personal
/// "Aktivitas membaca minggu ini".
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
/// `WeeklyActivityGroup`). Bila server belum mengirimnya (`null`), halaman
/// menampilkan pesan jujur lewat [emptyState], bukan kartu kosong.
class GroupWeeklyActivityCard extends StatelessWidget {
  final KhatamWeeklyActivityGroup activity;

  /// Indeks bar yang sedang dipilih (untuk menyebut tanggalnya).
  final int? selectedIndex;

  /// Dipanggil saat sebuah bar diketuk.
  final ValueChanged<int>? onBarTap;

  const GroupWeeklyActivityCard({
    super.key,
    required this.activity,
    this.selectedIndex,
    this.onBarTap,
  });

  /// Pesan jujur saat tak ada menit tercatat.
  ///
  /// Dipakai untuk dua jalur: payload `weeklyActivity` `null` (server belum
  /// mengirim) maupun `bars` kosong. Sebelumnya pesan ini ditulis dua kali —
  /// sekali di sini dengan `Container` berbingkai sendiri, sekali lagi di
  /// halaman — dengan kalimat identik tetapi tampilan berbeda.
  static Widget emptyState(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 20.0,
      padding: const EdgeInsets.fromLTRB(16.0, 15.0, 16.0, 14.0),
      child: Text(
        'Belum ada catatan menit membaca pekan ini.',
        style: typography.caption.copyWith(
          color: colors.muted,
          fontSize: 12.5,
          height: 1.45,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bars = activity.bars;

    if (bars.isEmpty) return emptyState(context);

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
      // Judul seksi dipasang di luar kartu (di halaman), jadi kartu hanya
      // menampilkan label "Menit / Hari" di kanan.
      title: '',
      totalMinutes: total,
      totalLabel: 'menit dibaca bersama',
      selectedIndex: selectedIndex,
      onBarTap: onBarTap,
    );
  }

  /// Tanggal lengkap satu bar, mis. "Senin, 12 Mei 2026".
  ///
  /// Disediakan untuk halaman yang memilih sebuah bar: server mengirim `date`
  /// per bar sejak awal, tetapi bar hanya berlabel satu huruf hari sehingga
  /// tak bisa dibedakan antar pekan.
  static String dateLabelOf(KhatamWeeklyBar bar) {
    final date = bar.date;
    return '${bar.day}, ${date.day} ${_month(date.month)} ${date.year}';
  }

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String _month(int month) =>
      (month >= 1 && month <= 12) ? _monthNames[month - 1] : '';
}

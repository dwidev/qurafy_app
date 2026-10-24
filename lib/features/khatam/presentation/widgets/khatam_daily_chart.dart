import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../analytics/presentation/widgets/reading_bar_chart.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/khatam_archive_day.dart';

/// Satu titik pada grafik harian arsip khatam.
class KhatamDailyPoint {
  final int dayNumber;
  final DateTime date;
  final int minutesRead;
  final int sessionCount;
  final bool isCompleted;

  const KhatamDailyPoint({
    required this.dayNumber,
    required this.date,
    required this.minutesRead,
    required this.sessionCount,
    required this.isCompleted,
  });

  /// Menit dibaca per hari dihitung dari sesi yang tercatat — angka yang sama
  /// dengan yang dipakai rekap mingguan, supaya tidak ada dua definisi "menit".
  factory KhatamDailyPoint.fromDay(KhatamArchiveDay day) {
    final seconds = day.sessions.fold<int>(
      0,
      (sum, session) => sum + (session.durationSeconds ?? 0),
    );
    return KhatamDailyPoint(
      dayNumber: day.dayNumber,
      date: day.scheduledDate,
      minutesRead: (seconds / 60).ceil(),
      sessionCount: day.sessions.length,
      isCompleted: day.status == 'completed' || day.status == 'done',
    );
  }
}

/// Grafik menit baca harian sepanjang perjalanan khatam.
///
/// Batangnya **memakai `ReadingBarChart` yang sama dengan halaman Statistik** —
/// gradasi hijau, label menit di atas tiap batang, nomor hari di bawah, garis
/// target putus-putus, dan baris total. Tidak ada gaya batang baru.
///
/// Perilakunya tetap seperti yang diminta: grafiknya **digeser mendatar** dari
/// hari pertama sampai hari terakhir khatam. `ReadingBarChart` mengunci tinggi
/// dan membagi lebarnya rata per batang, jadi grafik dirender selebar isi
/// (7 batang per layar) di dalam kanvas yang bisa digeser — satu tarikan jari
/// bisa melewati puluhan hari tanpa mengubah bentuk batangnya.
///
/// Ketuk pil hari di bawah grafik → rincian hari itu muncul tepat di bawah
/// grafik (inline, tanpa sheet).
class KhatamDailyChart extends StatefulWidget {
  final List<KhatamArchiveDay> days;

  /// Banyak batang per selebar layar. Tujuh supaya bentuknya sama dengan
  /// grafik mingguan di halaman Statistik.
  final int barsPerScreen;

  /// Target menit per hari. Bila diisi, `ReadingBarChart` menggambar garis
  /// putus-putus dan menandai batang yang mencapai target.
  final int? targetMinutes;

  const KhatamDailyChart({
    super.key,
    required this.days,
    this.barsPerScreen = 7,
    this.targetMinutes,
  });

  @override
  State<KhatamDailyChart> createState() => _KhatamDailyChartState();
}

class _KhatamDailyChartState extends State<KhatamDailyChart> {
  /// Indeks hari yang rinciannya terbuka; `null` = tertutup.
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant KhatamDailyChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Panjang daftar berubah (arsip dimuat ulang) → seleksi lama bisa
    // menunjuk hari yang sudah tidak ada.
    if ((_selectedIndex ?? 0) >= widget.days.length) {
      _selectedIndex = null;
    }
  }

  void _toggleSelection(int index) {
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (widget.days.isEmpty) {
      return QfSurfaceCard(
        radius: 16.0,
        padding: const EdgeInsets.all(QurafySpacing.space4),
        child: Text(
          'Belum ada aktivitas bacaan untuk digambarkan.',
          style: typography.caption.copyWith(color: colors.muted),
        ),
      );
    }

    final points = widget.days.map(KhatamDailyPoint.fromDay).toList();
    final selected = _selectedIndex;
    final totalMinutes = points.fold<int>(
      0,
      (sum, point) => sum + point.minutesRead,
    );
    final activeDays = points.where((p) => p.minutesRead > 0).length;

    return QfSurfaceCard(
      radius: 16.0,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space4,
              QurafySpacing.space4,
              0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aktivitas harian',
                        style: typography.label.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        'Geser grafik, ketuk hari untuk melihat sesinya.',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$totalMinutes',
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 20.0,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      'menit \u00b7 $activeDays hari',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),

          _buildScrollingChart(context, points),
          const SizedBox(height: QurafySpacing.space3),

          // Target ketuk untuk membuka rincian: pil hari, digeser mendatar
          // seiring grafiknya.
          SizedBox(
            height: 26.0,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
              ),
              itemCount: points.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6.0),
              itemBuilder: (context, index) => _DayChip(
                dayNumber: points[index].dayNumber,
                minutes: points[index].minutesRead,
                isSelected: selected == index,
                onTap: () => _toggleSelection(index),
              ),
            ),
          ),

          if (selected != null) ...[
            const SizedBox(height: QurafySpacing.space3),
            Divider(height: 1.0, color: colors.edgeSoft),
            _SelectedDayDetail(
              day: widget.days[selected],
              point: points[selected],
            ),
          ] else
            const SizedBox(height: QurafySpacing.space1),
        ],
      ),
    );
  }

  /// Grafik Statistik dirender selebar `barsPerScreen` batang per layar, lalu
  /// dibungkus scroll mendatar. Tinggi dan gaya batang sepenuhnya milik
  /// `ReadingBarChart`; hanya lebarnya yang dibuat melebihi layar.
  Widget _buildScrollingChart(
    BuildContext context,
    List<KhatamDailyPoint> points,
  ) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    // Lebar isi kartu = lebar layar dikurangi padding kiri-kanan kartu.
    final contentWidth = screenWidth - QurafySpacing.space8;
    final slotWidth = contentWidth / widget.barsPerScreen;
    final chartWidth = slotWidth * points.length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
        child: SizedBox(
          width: chartWidth,
          child: ReadingBarChart(
            points: [
              for (final point in points)
                DailyReadingPoint(
                  dayLabel: '${point.dayNumber}',
                  minutesRead: point.minutesRead,
                  isTargetMet:
                      widget.targetMinutes != null &&
                      point.minutesRead >= widget.targetMinutes!,
                ),
            ],
            targetMinutes: widget.targetMinutes,
            showHeader: false,
          ),
        ),
      ),
    );
  }
}

/// Pil nomor hari + menit: target ketuk untuk membuka rincian hari.
class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.dayNumber,
    required this.minutes,
    required this.isSelected,
    required this.onTap,
  });

  final int dayNumber;
  final int minutes;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.edgeSoft,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(
            color: isSelected ? colors.accent : Colors.transparent,
          ),
        ),
        child: Text(
          'Hari $dayNumber \u00b7 $minutes m',
          style: typography.caption.copyWith(
            color: isSelected ? colors.accent : colors.body,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            fontSize: 11.0,
          ),
        ),
      ),
    );
  }
}

/// Rincian hari terpilih: angka ringkas + daftar sesi bacaan.
class _SelectedDayDetail extends StatelessWidget {
  const _SelectedDayDetail({required this.day, required this.point});

  final KhatamArchiveDay day;
  final KhatamDailyPoint point;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final date = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(day.scheduledDate);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space4,
        QurafySpacing.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hari ${day.dayNumber}',
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 1.0),
                    Text(
                      date,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              _DetailStat(value: '${point.minutesRead}', label: 'menit'),
              const SizedBox(width: QurafySpacing.space4),
              _DetailStat(value: '${point.sessionCount}', label: 'sesi'),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          if (day.sessions.isEmpty)
            Text(
              'Tidak ada sesi membaca yang tercatat untuk hari ini.',
              style: typography.caption.copyWith(color: colors.muted),
            )
          else
            for (var i = 0; i < day.sessions.length; i++) ...[
              _SessionRow(session: day.sessions[i]),
              if (i < day.sessions.length - 1)
                const SizedBox(height: QurafySpacing.space2),
            ],
        ],
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          value,
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 15.0,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

/// Satu sesi membaca: jam, durasi, dan rentang posisi.
class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session});

  final KhatamArchiveSession session;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final startTime = DateFormat('HH:mm').format(session.startedAt.toLocal());
    final endTime = session.endedAt == null
        ? null
        : DateFormat('HH:mm').format(session.endedAt!.toLocal());
    final duration = session.durationSeconds == null
        ? 'durasi tidak tercatat'
        : '${(session.durationSeconds! / 60).ceil()} mnt';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: 10.0,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Sesi ${session.sessionNumber}',
                style: typography.caption.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.0,
                ),
              ),
              const Spacer(),
              Text(
                endTime == null ? startTime : '$startTime – $endTime',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                duration,
                style: typography.caption.copyWith(
                  color: colors.body,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3.0),
          Text(
            '${_pageLabel(session.startPosition)} → '
            '${session.endPosition == null ? 'tidak tercatat' : _pageLabel(session.endPosition!)}',
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }

  String _pageLabel(Position position) =>
      position.page > 0 ? 'Hal. ${position.page}' : 'Posisi tidak tercatat';
}

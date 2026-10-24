import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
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

/// Grafik batang menit baca **per hari** sepanjang perjalanan khatam.
///
/// Batang bisa digeser mendatar dari hari pertama sampai terakhir. Mengetuk
/// satu batang membuka rincian hari itu tepat di bawah grafik (tanpa sheet),
/// dan mengetuk lagi menutupnya. Memilih batang baru mengganti rincian yang
/// sedang terbuka.
class KhatamDailyChart extends StatefulWidget {
  final List<KhatamArchiveDay> days;

  /// Tinggi area batang. Lebar batang tetap 12, jadi grafik panjang tetap
  /// terbaca dan tingginya tidak ikut membengkak.
  final double barsHeight;

  const KhatamDailyChart({
    super.key,
    required this.days,
    this.barsHeight = 132.0,
  });

  @override
  State<KhatamDailyChart> createState() => _KhatamDailyChartState();
}

class _KhatamDailyChartState extends State<KhatamDailyChart> {
  /// Indeks hari yang rinciannya sedang terbuka; `null` = tertutup.
  int? _selectedIndex;

  static const double _barWidth = 12.0;
  static const double _barGap = 10.0;

  @override
  void didUpdateWidget(covariant KhatamDailyChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Panjang daftar berubah (mis. data dimuat ulang) → seleksi lama bisa
    // menunjuk hari yang sudah tidak ada. Tutup saja daripada menampilkan
    // rincian yang salah.
    if (oldWidget.days.length != widget.days.length &&
        (_selectedIndex ?? 0) >= widget.days.length) {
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
                        'Geser grafik, ketuk batang untuk melihat sesinya.',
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
                      'menit · $activeDays hari',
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
          _buildBars(context, points, selected),
          if (selected != null) ...[
            Divider(height: 1.0, color: colors.edgeSoft),
            _SelectedDayDetail(
              day: widget.days[selected],
              point: points[selected],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBars(
    BuildContext context,
    List<KhatamDailyPoint> points,
    int? selected,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    final highest = points
        .map((p) => p.minutesRead)
        .fold<int>(0, (a, b) => a > b ? a : b);
    // Skala punya lantai 30 menit supaya hari-hari pendek tidak tampak
    // menjulang setinggi hari terpanjang saat totalnya kecil.
    final scaleMax = highest > 30 ? highest.toDouble() : 30.0;

    return SizedBox(
      height: widget.barsHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
        itemCount: points.length,
        separatorBuilder: (_, _) => const SizedBox(width: _barGap),
        itemBuilder: (context, index) {
          final point = points[index];
          final isSelected = selected == index;
          final fraction = point.minutesRead <= 0
              ? 0.0
              : (point.minutesRead / scaleMax).clamp(0.06, 1.0);

          return GestureDetector(
            onTap: () => _toggleSelection(index),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: _barWidth + 16.0,
              child: Column(
                children: [
                  // Angka menit hanya muncul pada batang terpilih — grafik
                  // yang penuh angka tidak terbaca sebagai grafik.
                  SizedBox(
                    height: 16.0,
                    child: isSelected
                        ? Text(
                            '${point.minutesRead}m',
                            style: typography.caption.copyWith(
                              color: colors.ink,
                              fontSize: 10.0,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: fraction <= 0 ? 0.04 : fraction,
                        child: Container(
                          width: _barWidth,
                          decoration: BoxDecoration(
                            color: fraction <= 0
                                ? colors.edgeSoft
                                : (isSelected
                                      ? colors.accent
                                      : colors.accent.withValues(alpha: 0.55)),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4.0),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  // Label hari: nomor hari perjalanan, bukan nama hari —
                  // sumbu ini panjangnya sepanjang khatam, bukan sepekan.
                  Text(
                    '${point.dayNumber}',
                    style: typography.caption.copyWith(
                      color: isSelected ? colors.accent : colors.faint,
                      fontSize: 10.0,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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

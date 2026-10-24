import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/khatam_archive.dart';

/// Satu angka ringkas di dalam grid metrik ringkasan arsip.
class KhatamSummaryMetric {
  final IconData icon;
  final String label;
  final String value;

  const KhatamSummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
  });
}

/// Jam dan menit diringkas menjadi bentuk paling pendek yang tetap jujur:
/// "2 jam", "45 menit", atau "1 jam 20 menit". Nol menit tidak ditulis.
///
/// Dipakai juga oleh teks bagikan ringkasan, supaya angka yang dibagikan
/// sama bentuknya dengan angka yang tampil di layar.
String formatKhatamDuration(int hours, int minutes) {
  if (hours == 0) return '$minutes menit';
  if (minutes == 0) return '$hours jam';
  return '$hours jam $minutes menit';
}

/// Kartu utama ringkasan arsip — bahasa visual yang sama dengan hero card
/// halaman Statistik: angka besar sebagai fokus, unit di sampingnya, dan
/// keterangan pendukung di bawah.
class KhatamArchiveHeroCard extends StatelessWidget {
  final KhatamArchive archive;
  final String dateRange;
  final String primaryValue;
  final String primaryUnit;
  final String subtitle;

  const KhatamArchiveHeroCard({
    super.key,
    required this.archive,
    required this.dateRange,
    required this.primaryValue,
    required this.primaryUnit,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 16.0,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris atas: rentang tanggal sebagai konteks, lencana "Tuntas"
          // menandai bahwa arsip ini memang perjalanan yang selesai.
          Row(
            children: [
              Expanded(
                child: Text(
                  dateRange,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.0,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              const _DoneBadge(),
            ],
          ),
          const SizedBox(height: 10.0),

          // Angka utama: durasi perjalanan. Fokus tunggal kartu ini, sama
          // seperti hero Statistik yang memakai satu angka besar.
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                primaryValue,
                style: typography.fontVoice.copyWith(
                  fontSize: 36.0,
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                primaryUnit,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontWeight: FontWeight.w500,
                  fontSize: 15.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            subtitle,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 13.0,
            ),
          ),
          const SizedBox(height: 16.0),
          Divider(color: colors.edgeSoft, height: 1.0),
          const SizedBox(height: 12.0),

          // Tiga angka pendukung dalam satu baris — pola `AnalyticsHeroCard`:
          // label redup di atas, nilai tegas di bawah, tanpa ikon.
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  label: 'Halaman dibaca',
                  value: '${archive.pagesRead}',
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: _HeroMetric(
                  label: 'Waktu membaca',
                  value: _formatDuration(archive.totalReadingSeconds),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: _HeroMetric(
                  label: 'Surah awal',
                  value: archive.startingSurah.name,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Jam dan menit diringkas menjadi bentuk paling pendek yang tetap jujur:
  /// "2 jam", "45 menit", atau "1 jam 20 menit". Nol menit tidak ditulis.
  static String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    return formatKhatamDuration(hours, minutes);
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2.0),
        Text(
          value,
          style: typography.body.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 14.0,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _DoneBadge extends StatelessWidget {
  const _DoneBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(6.0),
        border: Border.all(
          color: colors.accent.withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.checkCheck, size: 11.0, color: colors.accent),
          const SizedBox(width: 4.0),
          Text(
            'Tuntas',
            style: typography.caption.copyWith(
              color: colors.accent,
              fontWeight: FontWeight.w600,
              fontSize: 11.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid metrik dua kolom — dipakai untuk rincian yang tidak cukup penting
/// untuk masuk ke hero card, tetapi tetap dibaca sebagai statistik.
class KhatamMetricGrid extends StatelessWidget {
  final List<KhatamSummaryMetric> metrics;

  const KhatamMetricGrid({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < metrics.length; i += 2) {
      final left = metrics[i];
      final right = i + 1 < metrics.length ? metrics[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _MetricTile(metric: left)),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _MetricTile(metric: right),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < metrics.length) {
        rows.add(const SizedBox(height: QurafySpacing.space3));
      }
    }

    return Column(children: rows);
  }
}

class _MetricTile extends StatelessWidget {
  final KhatamSummaryMetric metric;

  const _MetricTile({required this.metric});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 16.0,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(metric.icon, size: 16.0, color: colors.muted),
          const SizedBox(height: 10.0),
          Text(
            metric.value,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 17.0,
              height: 1.2,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2.0),
          Text(
            metric.label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Blok "Titik mulai": posisi awal, sumber, dan jumlah penyesuaian jadwal
/// dalam satu kartu bergaris tipis di dalam kartu permukaan.
class KhatamStartPointCard extends StatelessWidget {
  final String position;
  final String source;
  final int? adjustmentCount;

  const KhatamStartPointCard({
    super.key,
    required this.position,
    required this.source,
    this.adjustmentCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 16.0,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.mapPin, size: 16.0, color: colors.muted),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                position,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          Text(
            'Sumber mulai: $source',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
            ),
          ),
          if (adjustmentCount != null) ...[
            const SizedBox(height: 12.0),
            Divider(color: colors.edgeSoft, height: 1.0),
            const SizedBox(height: 10.0),
            Row(
              children: [
                Icon(
                  LucideIcons.calendarClock,
                  size: 14.0,
                  color: colors.muted,
                ),
                const SizedBox(width: QurafySpacing.space2),
                Text(
                  'Jadwal disesuaikan',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
                const Spacer(),
                Text(
                  '$adjustmentCount kali',
                  style: typography.caption.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Judul sekseksi ringkasan — memakai `QfSectionLabel` agar seragam dengan
/// halaman Statistik dan Pengaturan.
class KhatamSummarySectionLabel extends StatelessWidget {
  final String text;

  /// Keterangan kecil di kanan label, mis. jumlah hari pada daftar riwayat.
  final Widget? trailing;

  const KhatamSummarySectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) =>
      QfSectionLabel(text, trailing: trailing);
}

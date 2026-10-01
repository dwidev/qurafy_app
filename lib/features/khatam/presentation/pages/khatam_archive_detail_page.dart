import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../preview/khatam_archive_preview_data.dart';
import '../widgets/khatam_archive_day_card.dart';

class KhatamArchiveDetailPage extends StatelessWidget {
  const KhatamArchiveDetailPage({
    super.key,
    required this.planId,
    this.previewArchive,
  });

  final String planId;
  final KhatamArchivePreview? previewArchive;

  @override
  Widget build(BuildContext context) {
    final archive =
        previewArchive ??
        khatamArchivePreviewItems
            .where((item) => item.planId == planId)
            .firstOrNull;

    if (archive == null) return const _ArchiveNotFoundView();

    final colors = context.colors;
    final typography = context.typography;
    final startDate = DateFormat(
      'd MMMM yyyy',
      'id_ID',
    ).format(DateTime.parse(archive.startDate));
    final completedDate = DateFormat(
      'd MMMM yyyy',
      'id_ID',
    ).format(DateTime.parse(archive.completedAt).toLocal());
    final hours = archive.totalReadingSeconds ~/ 3600;
    final minutes = (archive.totalReadingSeconds % 3600) ~/ 60;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Ringkasan khatam',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space3,
          QurafySpacing.space4,
          QurafySpacing.space8,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
            ),
            child: Text(
              'Preview desain · data contoh',
              style: typography.caption.copyWith(color: colors.body),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            archive.title,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 22.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            '$startDate — $completedDate',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.edgeSoft),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
            ),
            child: Column(
              children: [
                _ArchiveMetric(
                  icon: LucideIcons.calendarDays,
                  label: 'Durasi perjalanan',
                  value: '${archive.totalDays} hari',
                ),
                _MetricDivider(color: colors.edgeSoft),
                _ArchiveMetric(
                  icon: LucideIcons.clock3,
                  label: 'Waktu membaca',
                  value: _formatDuration(hours, minutes),
                ),
                _MetricDivider(color: colors.edgeSoft),
                _ArchiveMetric(
                  icon: LucideIcons.bookOpen,
                  label: 'Halaman unik dibaca',
                  value: '${archive.pagesRead} halaman',
                ),
                _MetricDivider(color: colors.edgeSoft),
                _ArchiveMetric(
                  icon: LucideIcons.bookMarked,
                  label: 'Surah awal',
                  value: archive.startingSurahName,
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          Text(
            'Titik mulai',
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 16.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Halaman ${archive.startPage} · Surah ${archive.startSurah}:${archive.startVerse} · Juz ${archive.startJuz}',
            style: typography.body.copyWith(color: colors.body, fontSize: 14.0),
          ),
          const SizedBox(height: QurafySpacing.space6),
          if (archive.adjustmentCount case final adjustmentCount?)
            _ArchiveMetric(
              icon: LucideIcons.calendarClock,
              label: 'Penyesuaian jadwal',
              value: '$adjustmentCount kali',
            )
          else
            Text(
              'Riwayat penyesuaian tidak tersedia untuk khatam lama.',
              style: typography.caption.copyWith(color: colors.muted),
            ),
          const SizedBox(height: QurafySpacing.space6),
          Text(
            'Riwayat bacaan',
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 16.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            'Jadwal harian dan sesi membaca yang tercatat.',
            style: typography.caption.copyWith(color: colors.muted),
          ),
          const SizedBox(height: QurafySpacing.space3),
          if (archive.readingDays.isEmpty)
            Text(
              'Belum ada riwayat bacaan yang tersedia.',
              style: typography.caption.copyWith(color: colors.muted),
            )
          else
            for (
              var index = 0;
              index < archive.readingDays.length;
              index++
            ) ...[
              KhatamArchiveDayCard(day: archive.readingDays[index]),
              if (index < archive.readingDays.length - 1)
                const SizedBox(height: QurafySpacing.space2),
            ],
          const SizedBox(height: QurafySpacing.space6),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(LucideIcons.download, size: 18.0),
            label: const Text('Ekspor riwayat · segera tersedia'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48.0),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int hours, int minutes) {
    if (hours == 0) return '$minutes menit';
    if (minutes == 0) return '$hours jam';
    return '$hours jam $minutes menit';
  }
}

class _ArchiveMetric extends StatelessWidget {
  const _ArchiveMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
      child: Row(
        children: [
          Icon(icon, size: 18.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Text(
              label,
              style: typography.caption.copyWith(color: colors.muted),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 14.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Divider(height: 1.0, color: color);
}

class _ArchiveNotFoundView extends StatelessWidget {
  const _ArchiveNotFoundView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan khatam')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(QurafySpacing.space8),
          child: Text(
            'Arsip khatam tidak ditemukan.',
            style: typography.body.copyWith(color: colors.muted),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

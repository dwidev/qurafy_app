import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../preview/khatam_archive_preview_data.dart';

class KhatamArchiveDayCard extends StatelessWidget {
  const KhatamArchiveDayCard({super.key, required this.day});

  final KhatamArchiveDayPreview day;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final date = DateFormat(
      'd MMM yyyy',
      'id_ID',
    ).format(DateTime.parse(day.scheduledDate));

    return Card(
      margin: EdgeInsets.zero,
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.edgeSoft),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey('archive-day-${day.dayNumber}'),
        tilePadding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space2,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          0,
          QurafySpacing.space4,
          QurafySpacing.space4,
        ),
        leading: Container(
          width: 40.0,
          height: 40.0,
          decoration: BoxDecoration(
            color: colors.edgeSoft,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          ),
          alignment: Alignment.center,
          child: Text(
            '${day.dayNumber}',
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 14.0,
            ),
          ),
        ),
        title: Text(
          'Hari ke-${day.dayNumber}',
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 15.0,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: QurafySpacing.space1),
          child: Text(
            '$date · ${_positionRange(day.startPosition, day.endPosition)}',
            style: typography.caption.copyWith(color: colors.muted),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _StatusLabel(status: day.status),
            const SizedBox(height: QurafySpacing.space1),
            Text(
              '${day.sessions.length} sesi',
              style: typography.caption.copyWith(color: colors.muted),
            ),
          ],
        ),
        children: [
          Divider(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: QurafySpacing.space3),
          if (day.sessions.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Tidak ada sesi membaca yang tercatat untuk hari ini.',
                style: typography.caption.copyWith(color: colors.muted),
              ),
            )
          else
            for (var index = 0; index < day.sessions.length; index++) ...[
              _ArchiveSessionRow(session: day.sessions[index]),
              if (index < day.sessions.length - 1)
                const SizedBox(height: QurafySpacing.space2),
            ],
        ],
      ),
    );
  }

  String _positionRange(
    KhatamArchivePositionPreview start,
    KhatamArchivePositionPreview end,
  ) {
    final startPage = start.page == null ? '—' : 'Hal. ${start.page}';
    final endPage = end.page == null ? '—' : 'Hal. ${end.page}';
    return '$startPage – $endPage';
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final String? status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final (label, icon, color) = switch (status) {
      'completed' => ('Selesai', LucideIcons.check, colors.accent),
      'missed' => ('Terlewat', LucideIcons.clock3, colors.muted),
      _ => ('Tidak tercatat', LucideIcons.minus, colors.muted),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.0, color: color),
        const SizedBox(width: QurafySpacing.space1),
        Text(
          label,
          style: typography.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ArchiveSessionRow extends StatelessWidget {
  const _ArchiveSessionRow({required this.session});

  final KhatamArchiveSessionPreview session;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final startedAt = DateTime.parse(session.startedAt).toLocal();
    final startTime = DateFormat('HH:mm').format(startedAt);
    final endTime = session.endedAt == null
        ? null
        : DateFormat('HH:mm')
              .format(DateTime.parse(session.endedAt!).toLocal());
    final duration = session.durationSeconds == null
        ? 'Durasi tidak tercatat'
        : _formatDuration(session.durationSeconds!);
    final startPosition = _formatPosition(session.startPosition);
    final endPosition =
        session.endPosition.page == null &&
            session.endPosition.surahName == null &&
            session.endPosition.verse == null
        ? 'Posisi akhir tidak tercatat'
        : _formatPosition(session.endPosition);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space3),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border.all(color: colors.edgeSoft),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sesi ${session.sessionNumber}',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.0,
                  ),
                ),
              ),
              Text(
                duration,
                style: typography.caption.copyWith(color: colors.muted),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            '$startPosition → $endPosition',
            style: typography.caption.copyWith(color: colors.body),
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            endTime == null
                ? 'Mulai $startTime · waktu selesai tidak tercatat'
                : '$startTime – $endTime',
            style: typography.caption.copyWith(color: colors.muted),
          ),
        ],
      ),
    );
  }

  String _formatPosition(KhatamArchivePositionPreview position) {
    final segments = <String>[];
    if (position.page != null) segments.add('Hal. ${position.page}');
    final surah = position.surahName;
    final verse = position.verse;
    if (surah != null && verse != null) {
      segments.add('$surah:$verse');
    } else if (surah != null) {
      segments.add(surah);
    } else if (verse != null) {
      segments.add('Ayat $verse');
    }
    return segments.isEmpty ? 'Posisi tidak tercatat' : segments.join(' · ');
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds / 60).ceil();
    return '$minutes mnt';
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/khatam_archive_day.dart';

/// Satu hari perjalanan pada daftar riwayat bacaan arsip.
///
/// Dibaca sebagai baris statistik, bukan kartu terpisah: nomor hari sebagai
/// penanda di kiri, posisi bacaan sebagai isi, status sebagai penutup di kanan.
/// Sesi membaca dibuka lewat [ExpansionTile] hanya bila memang ada sesi.
class KhatamArchiveDayCard extends StatelessWidget {
  const KhatamArchiveDayCard({super.key, required this.day});

  final KhatamArchiveDay day;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final date = DateFormat('d MMM yyyy', 'id_ID').format(day.scheduledDate);

    return QfSurfaceCard(
      radius: 16.0,
      padding: EdgeInsets.zero,
      child: Theme(
        // Garis pemisah bawaan ExpansionTile dimatikan: kartu ini tidak
        // memakai garis atas/bawah, hanya divider di dalam isi yang dibuka.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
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
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: _DayNumber(dayNumber: day.dayNumber),
          title: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Hari ${day.dayNumber}',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  date,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3.0),
            child: Text(
              _positionRange(day.startPosition, day.endPosition),
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 12.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          trailing: _StatusPill(
            status: day.status,
            sessionCount: day.sessions.length,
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
      ),
    );
  }

  String _positionRange(Position start, Position? end) {
    final startPage = start.page > 0 ? 'Hal. ${start.page}' : '—';
    final endPage = (end?.page ?? 0) > 0 ? 'Hal. ${end!.page}' : '—';
    return '$startPage – $endPage';
  }
}

/// Nomor hari sebagai penanda tenang: kotak `edgeSoft`, angka `ink`.
class _DayNumber extends StatelessWidget {
  const _DayNumber({required this.dayNumber});

  final int dayNumber;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: 38.0,
      height: 38.0,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      ),
      alignment: Alignment.center,
      child: Text(
        '$dayNumber',
        style: typography.caption.copyWith(
          color: colors.ink,
          fontWeight: FontWeight.w600,
          fontSize: 13.0,
        ),
      ),
    );
  }
}

/// Status hari + jumlah sesi dalam satu pil — menggantikan dua baris teks
/// bertumpuk di trailing agar tinggi baris tetap sama antar hari.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.sessionCount});

  final String? status;
  final int sessionCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final (label, color) = switch (status) {
      'completed' => ('Selesai', colors.accent),
      'missed' => ('Terlewat', colors.muted),
      _ => ('Tidak tercatat', colors.muted),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
          decoration: BoxDecoration(
            color: label == 'Selesai' ? colors.accentSoft : colors.edgeSoft,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          ),
          child: Text(
            label,
            style: typography.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 11.0,
            ),
          ),
        ),
        if (sessionCount > 0) ...[
          const SizedBox(width: QurafySpacing.space2),
          Text(
            '$sessionCount sesi',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
            ),
          ),
        ],
      ],
    );
  }
}

class _ArchiveSessionRow extends StatelessWidget {
  const _ArchiveSessionRow({required this.session});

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
        ? 'Durasi tidak tercatat'
        : _formatDuration(session.durationSeconds!);
    final startPosition = _formatPosition(session.startPosition);
    final endPosition = session.endPosition == null
        ? 'Posisi akhir tidak tercatat'
        : _formatPosition(session.endPosition!);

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
              Text(
                'Sesi ${session.sessionNumber}',
                style: typography.caption.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
              const Spacer(),
              Text(
                endTime == null ? '$startTime · ' : '$startTime – $endTime',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                duration,
                style: typography.caption.copyWith(
                  color: colors.body,
                  fontWeight: FontWeight.w600,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5.0),
          Text(
            '$startPosition → $endPosition',
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 12.0,
            ),
          ),
          if (endTime == null) ...[
            const SizedBox(height: 2.0),
            Text(
              'Waktu selesai tidak tercatat',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.0,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatPosition(Position position) {
    final segments = <String>[];
    if (position.page > 0) segments.add('Hal. ${position.page}');
    final surahId = position.surahNameId;
    final surahAr = position.surahNameArabic;
    final verse = position.verse;
    if (surahId.isNotEmpty && verse > 0) {
      segments.add('$surahId:$verse');
    } else if (surahAr.isNotEmpty && verse > 0) {
      segments.add('$surahAr:$verse');
    } else if (surahId.isNotEmpty) {
      segments.add(surahId);
    } else if (surahAr.isNotEmpty) {
      segments.add(surahAr);
    } else if (verse > 0) {
      segments.add('Ayat $verse');
    }
    return segments.isEmpty ? 'Posisi tidak tercatat' : segments.join(' · ');
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds / 60).ceil();
    return '$minutes mnt';
  }
}

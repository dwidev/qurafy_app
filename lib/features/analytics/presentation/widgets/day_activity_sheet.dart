import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/daily_stat_item.dart';
import '../../domain/entities/recent_session_item.dart';
import 'reading_history_tile.dart';

class DayActivitySheet extends StatelessWidget {
  final DateTime date;
  final DailyStatItem? dailyStat;
  final List<RecentSessionItem> sessions;

  const DayActivitySheet({
    super.key,
    required this.date,
    this.dailyStat,
    this.sessions = const [],
  });

  static Future<void> show(
    BuildContext context, {
    required DateTime date,
    DailyStatItem? dailyStat,
    List<RecentSessionItem> sessions = const [],
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DayActivitySheet(
        date: date,
        dailyStat: dailyStat,
        sessions: sessions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final formattedDate = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);
    final totalDurationMins = dailyStat != null
        ? (dailyStat!.durationSeconds / 60).round()
        : 0;
    final pagesRead = dailyStat?.pagesRead ?? 0;
    final versesRead = dailyStat?.versesRead ?? 0;
    final sessionCount = dailyStat?.sessionCount ?? sessions.length;
    final isTargetMet = dailyStat?.isTargetMet ?? false;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      padding: const EdgeInsets.only(
        top: QurafySpacing.space3,
        left: QurafySpacing.space4,
        right: QurafySpacing.space4,
        bottom: QurafySpacing.space6,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(QurafySpacing.radiusXl),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.edge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  LucideIcons.calendar,
                  size: 20,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aktivitas Tilawah',
                      style: typography.heading.copyWith(
                        fontSize: 16.0,
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedDate,
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
              if (isTargetMet)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.checkCheck,
                        size: 13,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Target Tercapai',
                        style: typography.caption.copyWith(
                          color: colors.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Summary Mini Grid (Selalu terisi dari dailyStats)
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space3),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatTile(
                  label: 'Durasi',
                  value: totalDurationMins > 60
                      ? '${(totalDurationMins / 60.0).toStringAsFixed(1)} Jam'
                      : '$totalDurationMins mnt',
                  colors: colors,
                  typography: typography,
                ),
                Container(width: 1, height: 28, color: colors.edgeSoft),
                _buildStatTile(
                  label: 'Halaman',
                  value: '$pagesRead Hal',
                  colors: colors,
                  typography: typography,
                ),
                Container(width: 1, height: 28, color: colors.edgeSoft),
                _buildStatTile(
                  label: 'Ayat',
                  value: '$versesRead Ayat',
                  colors: colors,
                  typography: typography,
                ),
                Container(width: 1, height: 28, color: colors.edgeSoft),
                _buildStatTile(
                  label: 'Sesi',
                  value: '$sessionCount Sesi',
                  colors: colors,
                  typography: typography,
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Sesi Detail List (atau ringkasan jika tanggal lama di luar recentLimit)
          Text(
            'RINCIAN SESI',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              fontSize: 11.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),

          if (sessions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(QurafySpacing.space4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.bookOpen, size: 20, color: colors.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tilawah Tercatat ($pagesRead Halaman)',
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$sessionCount sesi tilawah diselesaikan pada tanggal ini',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: sessions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final session = sessions[index];
                  final durationMins = (session.durationSeconds / 60).round();
                  final timeStr = DateFormat('HH:mm')
                      .format(session.startedAt.toLocal());

                  String pagesOrVerses;
                  if (session.startPosition != null &&
                      session.endPosition != null) {
                    final startP = session.startPosition!.page ?? 0;
                    final endP = session.endPosition!.page ?? 0;
                    pagesOrVerses = startP == endP
                        ? 'Hal $startP'
                        : 'Hal $startP - $endP';
                  } else if (session.pagesRead > 0) {
                    pagesOrVerses = '${session.pagesRead} Halaman';
                  } else {
                    pagesOrVerses = '${session.versesRead} Ayat';
                  }

                  return ReadingHistoryTile(
                    item: ReadingHistoryItem(
                      title: session.title,
                      dateText: '$timeStr (Sesi #${index + 1})',
                      durationMinutes: durationMins,
                      pagesOrVerses: pagesOrVerses,
                      isCompleted: session.isCompleted,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required String label,
    required String value,
    required dynamic colors,
    required dynamic typography,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: typography.caption.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 12.0,
          ),
        ),
      ],
    );
  }
}

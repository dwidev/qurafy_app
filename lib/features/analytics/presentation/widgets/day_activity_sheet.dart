import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/monthly_overview.dart';
import '../../domain/entities/recent_session_item.dart';
import 'reading_history_tile.dart';

class DayActivitySheet extends StatelessWidget {
  final DateTime date;
  final MonthlyCalendarDayItem? calendarDay;
  final List<RecentSessionItem> sessions;

  const DayActivitySheet({
    super.key,
    required this.date,
    this.calendarDay,
    this.sessions = const [],
  });

  static Future<void> show(
    BuildContext context, {
    required DateTime date,
    MonthlyCalendarDayItem? calendarDay,
    List<RecentSessionItem> sessions = const [],
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DayActivitySheet(
        date: date,
        calendarDay: calendarDay,
        sessions: sessions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    final formattedDate = DateFormat('EEEE, d MMMM yyyy').format(date);
    final totalDurationMins = calendarDay?.duration.minutes ?? 0;
    final pagesRead = calendarDay?.pagesRead ?? 0;
    final sessionCount = sessions.length;
    final isTargetMet = calendarDay?.status == 'completed';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.edge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formattedDate,
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.analyticsActivityTitle,
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(LucideIcons.x, size: 20, color: colors.faint),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Divider(color: colors.edgeSoft, height: 1),

          // Content
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(QurafySpacing.space4),
              children: [
                // Status banner
                Container(
                  padding: const EdgeInsets.all(QurafySpacing.space3),
                  decoration: BoxDecoration(
                    color: isTargetMet ? colors.accentSoft : colors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isTargetMet ? colors.accent : colors.edgeSoft,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isTargetMet
                            ? LucideIcons.checkCircle2
                            : LucideIcons.circleDashed,
                        size: 18,
                        color: isTargetMet ? colors.accent : colors.muted,
                      ),
                      const SizedBox(width: QurafySpacing.space2),
                      Expanded(
                        child: Text(
                          isTargetMet
                              ? l10n.analyticsActivityTargetReached
                              : (totalDurationMins > 0
                                    ? l10n.analyticsActivityInProgress
                                    : l10n.analyticsActivityNone),
                          style: typography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isTargetMet ? colors.accent : colors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // Summary Mini Grid
                Container(
                  padding: const EdgeInsets.all(QurafySpacing.space3),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.edgeSoft, width: 1),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatTile(
                        label: l10n.analyticsMetricDuration,
                        value: l10n.analyticsMinutesValue(totalDurationMins),
                        colors: colors,
                        typography: typography,
                      ),
                      Container(width: 1, height: 28, color: colors.edgeSoft),
                      _buildStatTile(
                        label: l10n.analyticsMetricPages,
                        value: l10n.analyticsPagesValue(pagesRead),
                        colors: colors,
                        typography: typography,
                      ),
                      Container(width: 1, height: 28, color: colors.edgeSoft),
                      _buildStatTile(
                        label: l10n.analyticsMetricSessions,
                        value: l10n.analyticsSessionsValue(sessionCount),
                        colors: colors,
                        typography: typography,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // Session list
                Text(
                  l10n.analyticsActivitySessionsHeader(sessions.length),
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),

                if (sessions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: QurafySpacing.space4,
                    ),
                    child: Center(
                      child: Text(
                        l10n.analyticsActivityNoSessions,
                        style: typography.caption.copyWith(color: colors.muted),
                      ),
                    ),
                  )
                else
                  ...sessions.map((session) {
                    final durationMins = session.duration.minutes;
                    final timeRange = session.endedAt != null
                        ? '${DateFormat('HH:mm').format(session.startedAt.toLocal())} - ${DateFormat('HH:mm').format(session.endedAt!.toLocal())}'
                        : DateFormat('HH:mm')
                              .format(session.startedAt.toLocal());

                    String pagesOrVerses;
                    if (session.startPosition != null &&
                        session.endPosition != null) {
                      final startP = session.startPosition!.page;
                      final endP = session.endPosition!.page;
                      pagesOrVerses = startP == endP
                          ? l10n.analyticsPageShort(startP)
                          : l10n.analyticsPageRangeShort(startP, endP);
                    } else if (session.pagesRead > 0) {
                      pagesOrVerses = l10n.analyticsPagesValue(
                        session.pagesRead,
                      );
                    } else if (session.versesRead > 0) {
                      pagesOrVerses = l10n.analyticsVersesValue(
                        session.versesRead,
                      );
                    } else {
                      pagesOrVerses = l10n.analyticsMinutesValue(durationMins);
                    }

                    final item = ReadingHistoryItem(
                      title: session.title,
                      dateText: timeRange,
                      durationMinutes: durationMins,
                      pagesOrVerses: pagesOrVerses,
                      isCompleted: session.isCompleted,
                      scope: session.scope,
                      positionRange: _positionRange(session),
                      scheduleId: session.scheduleId,
                      groupId: session.groupId,
                      slotId: session.slotId,
                    );

                    return ReadingHistoryTile(
                      item: item,
                      onShare: readingHistoryShareAction(context, item),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Rentang posisi ringkas dari sebuah sesi, mis. "Al-Baqarah 2:142 → 2:176".
  String? _positionRange(RecentSessionItem session) {
    final start = session.startPosition;
    final end = session.endPosition;
    if (start == null && end == null) return null;
    final startText = start != null
        ? '${start.surahNameId} ${start.surah}:${start.verse}'
        : '—';
    final endText = end != null
        ? '${end.surahNameId} ${end.surah}:${end.verse}'
        : '—';
    return '$startText → $endText';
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
          value,
          style: typography.subheading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }
}

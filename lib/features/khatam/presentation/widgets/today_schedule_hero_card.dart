import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/khatam_schedule.dart';
import 'reading_session_history_sheet.dart';
import 'recovery_plan_sheet.dart';

class TodayScheduleHeroCard extends StatelessWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;
  final KhatamSchedule? schedule;
  final int daysDone;
  final String scheduleStatus;
  final bool isLocked;
  final void Function(KhatamSchedule schedule)? onOpenSchedule;

  const TodayScheduleHeroCard({
    super.key,
    required this.plan,
    this.overview,
    this.schedule,
    required this.daysDone,
    required this.scheduleStatus,
    required this.isLocked,
    this.onOpenSchedule,
  });

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    if (month >= 1 && month <= 12) {
      return months[month - 1];
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final scheduleVerseRange =
        schedule?.formattedVerseRange ?? 'Memuat jadwal...';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF222222), Color(0xFF121212)]
              : const [Color(0xFF26292B), Color(0xFF0D0F10)],
        ),
        border: isDark
            ? Border.all(color: colors.edge.withValues(alpha: 0.6), width: 1)
            : Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  isLocked
                      ? 'JADWAL TERLEWAT • PERLU PENYESUAIAN'
                      : 'HARI KE-${schedule?.dayNumber ?? daysDone} • ${scheduleStatus.toUpperCase()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.0,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (schedule?.scheduledDate != null)
                Text(
                  '${schedule!.scheduledDate.day} ${_getMonthName(schedule!.scheduledDate.month)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  scheduleVerseRange,
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 21.0,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (schedule != null &&
                  schedule!.formattedArabicSurahName.isNotEmpty) ...[
                const SizedBox(width: 10),
                Text(
                  schedule!.formattedArabicSurahName,
                  textDirection: TextDirection.rtl,
                  style: typography.arabic.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 18.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HALAMAN',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 9.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${schedule?.startPosition.page ?? 1}–${schedule?.endPosition.page ?? 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'JUZ',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 9.0,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Juz ${schedule?.startPosition.juz ?? 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ESTIMASI',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 9.0,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          schedule?.estimatedReading != null
                              ? '~${schedule!.estimatedReading}'
                              : '~15 mnt',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (schedule != null &&
              !schedule!.isCompleted &&
              schedule!.hasSessions) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                ReadingSessionHistorySheet.show(
                  context,
                  scheduleId: schedule!.id,
                  dayNumber: schedule!.dayNumber,
                  scheduleTitle: schedule!.formattedVerseRange,
                  totalDurationMinutes: schedule!.totalSessionMinutes,
                  onContinueReading: () => onOpenSchedule?.call(schedule!),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.history,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${schedule!.sessionCount} Sesi Tercatat • ${schedule!.totalSessionMinutes} mnt${schedule!.lastReadPosition != null ? " (Terakhir: ${schedule!.lastReadPosition!.surahName ?? 'Ayat'}: ${schedule!.lastReadPosition!.verse ?? 1})" : ""}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: isLocked
                ? ElevatedButton(
                    onPressed: () => RecoveryPlanSheet.show(
                      context,
                      plan: plan,
                      overview: overview,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.refreshCw,
                          size: 16,
                          color: Colors.black,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Sesuaikan Jadwal',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                  )
                : (schedule != null && schedule!.isCompleted)
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.accent.withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.checkCircle2,
                              size: 17,
                              color: colors.accent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Target Hari Ini Selesai',
                              style: typography.body.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.0,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Alhamdulillah',
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.0,
                          ),
                        ),
                      ],
                    ),
                  )
                : ElevatedButton(
                    onPressed: schedule != null
                        ? () => onOpenSchedule?.call(schedule!)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      (schedule != null && schedule!.hasSessions)
                          ? 'Lanjutkan Membaca'
                          : 'Mulai Membaca',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

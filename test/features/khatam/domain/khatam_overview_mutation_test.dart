import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';

void main() {
  group('KhatamOverviewMutationX Extension', () {
    final schedule1 = KhatamSchedule(
      id: 'sch-1',
      planId: 'plan-1',
      dayNumber: 1,
      scheduledDate: DateTime(2026, 9, 6),
      startPosition: const Position(
        page: 1,
        surah: 1,
        verse: 1,
        juz: 1,
        surahNameId: 'Al-Fatihah',
        surahNameArabic: 'الفاتحة',
      ),
      endPosition: const Position(
        page: 10,
        surah: 2,
        verse: 62,
        juz: 1,
        surahNameId: 'Al-Baqarah',
        surahNameArabic: 'البقرة',
      ),
      status: 'today',
    );

    final schedule2 = KhatamSchedule(
      id: 'sch-2',
      planId: 'plan-1',
      dayNumber: 2,
      scheduledDate: DateTime(2026, 9, 7),
      startPosition: const Position(
        page: 11,
        surah: 2,
        verse: 63,
        juz: 1,
        surahNameId: 'Al-Baqarah',
        surahNameArabic: 'البقرة',
      ),
      endPosition: const Position(
        page: 20,
        surah: 2,
        verse: 141,
        juz: 1,
        surahNameId: 'Al-Baqarah',
        surahNameArabic: 'البقرة',
      ),
    );

    final plan = KhatamPlan(
      id: 'plan-1',
      userId: 'user-1',
      name: 'Ramadhan',
      startPosition: const Position(
        page: 1,
        surah: 1,
        verse: 1,
        juz: 1,
        surahNameId: 'Al-Fatihah',
        surahNameArabic: 'الفاتحة',
      ),
      startDate: DateTime(2026, 9, 6),
      targetDate: DateTime(2026, 10, 6),
      status: 'active',
    );

    final overview = KhatamOverview(
      plan: plan,
      todaySchedule: schedule1,
      schedules: [schedule1, schedule2],
      consistency: const [
        KhatamConsistencyDay(date: '2026-09-06', status: 'today'),
      ],
      totalDays: 30,
      completedDays: 0,
      missedDays: 0,
      remainingDays: 30,
      currentDay: 1,
      totalPages: 604,
      readPages: 0,
      progressPercentage: 0.0,
      status: 'active',
      streakDays: 0,
    );

    test(
      'applyReadingSession updates todaySchedule and schedules in overview',
      () {
        final session = ReadingSession(
          id: 'ses-1',
          scheduleId: 'sch-1',
          sessionNumber: 1,
          startPosition: const Position(
            page: 1,
            surah: 1,
            verse: 1,
            juz: 1,
            surahNameId: 'Al-Fatihah',
            surahNameArabic: 'الفاتحة',
          ),
          endPosition: const Position(
            page: 3,
            surah: 2,
            verse: 10,
            juz: 1,
            surahNameId: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
          ),
          startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
          endedAt: DateTime.now(),
          duration: ReadingDuration(seconds: 300, minutes: 5, hours: 0.1),
        );

        final updated = overview.applyReadingSession(session);

        expect(updated.todaySchedule?.sessionCount, 1);
        expect(updated.todaySchedule?.lastReadPosition?.verse, 10);
        expect(updated.schedules.first.sessionCount, 1);
        expect(updated.schedules[1].sessionCount, 0);
      },
    );

    test('applyScheduleCompleted updates status, consistency, and progress in overview', () {
      final result = CompleteScheduleResult(
        scheduleId: 'sch-1',
        status: 'completed',
        isPlanCompleted: false,
        progress: const KhatamProgress(
          dayNumber: 1,
          totalDays: 30,
          percentCompleted: 3,
          daysRemaining: 29,
          streak: 1,
          exactDaysDone: 1,
        ),
      );

      final updated = overview.applyScheduleCompleted(result);

      expect(updated.todaySchedule?.status, 'completed');
      expect(updated.schedules.first.status, 'completed');
      expect(updated.consistency.first.status, 'completed');
      expect(updated.exactDaysDone, 1);
      expect(updated.completedDays, 1);
      expect(updated.remainingDays, 29);
      expect(updated.streakDays, 1);
    });
  });
}

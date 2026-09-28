import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';

void main() {
  group('ReadingSession & SessionSummary Entities', () {
    final now = DateTime.now();

    final session = ReadingSession(
      id: 'ses-1',
      scheduleId: 'sch-1',
      sessionNumber: 1,
      startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
      endPosition: const ReadingPosition(page: 2, surah: 2, verse: 10),
      startedAt: now.subtract(const Duration(minutes: 10)),
      endedAt: now,
      durationSeconds: 600,
    );

    test('calculates duration in minutes correctly', () {
      expect(session.durationMinutes, 10);
    });

    test('SessionSummary calculates total duration minutes correctly', () {
      const summary = SessionSummary(
        sessionCount: 2,
        totalDurationSeconds: 1080,
        lastReadPosition: ReadingPosition(page: 4, surah: 2, verse: 25),
      );

      expect(summary.sessionCount, 2);
      expect(summary.totalDurationMinutes, 18);
      expect(summary.lastReadPosition?.verse, 25);
    });

    test('KhatamSchedule calculates resumePosition accurately based on last session', () {
      final scheduleWithoutSessions = KhatamSchedule(
        id: 'sch-1',
        planId: 'p-1',
        dayNumber: 1,
        scheduledDate: DateTime(2026, 9, 6),
        startPosition: const ReadingPosition(
          page: 1,
          surah: 1,
          verse: 1,
          surahName: 'Al-Fatihah',
        ),
        endPosition: const ReadingPosition(
          page: 8,
          surah: 2,
          verse: 56,
          surahName: 'Al-Baqarah',
        ),
      );

      expect(scheduleWithoutSessions.resumePosition.verse, 1);
      expect(
        scheduleWithoutSessions.formattedResumeVerseRange,
        'Al-Fatihah 1 → Al-Baqarah 56',
      );

      // `sessionSummary` di `copyWith` bertipe `ValueGetter`: ringkasannya
      // dibangun saat dipakai, bukan saat argumennya disusun.
      final scheduleWithSessions = scheduleWithoutSessions.copyWith(
        sessionSummary: () => const SessionSummary(
          sessionCount: 2,
          totalDurationSeconds: 1080,
          lastReadPosition: ReadingPosition(
            page: 4,
            surah: 2,
            verse: 25,
            surahName: 'Al-Baqarah',
          ),
        ),
      );

      expect(scheduleWithSessions.resumePosition.surah, 2);
      expect(scheduleWithSessions.resumePosition.verse, 26);
      expect(
        scheduleWithSessions.formattedResumeVerseRange,
        'Al-Baqarah 26 → 56',
      );
    });
  });

  group('KhatamScheduleMutationX Extension', () {
    final schedule = KhatamSchedule(
      id: 'sch-1',
      planId: 'p-1',
      dayNumber: 1,
      scheduledDate: DateTime(2026, 9, 6),
      startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
      endPosition: const ReadingPosition(page: 10, surah: 2, verse: 62),
      status: 'today',
    );

    final session = ReadingSession(
      id: 'ses-1',
      scheduleId: 'sch-1',
      sessionNumber: 1,
      startPosition: const ReadingPosition(page: 1, surah: 1, verse: 1),
      endPosition: const ReadingPosition(page: 3, surah: 2, verse: 15),
      startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      endedAt: DateTime.now(),
      durationSeconds: 300,
    );

    test(
      'KhatamSchedule.applyReadingSession updates summary and appends session',
      () {
        final updated = schedule.applyReadingSession(session);

        expect(updated.sessionCount, 1);
        expect(updated.totalSessionMinutes, 5);
        expect(updated.lastReadPosition?.verse, 15);
        expect(updated.sessions.length, 1);
        expect(updated.sessions.first.id, 'ses-1');
      },
    );

    test('KhatamSchedule.applyReadingSession ignores session for different scheduleId', () {
      final foreignSession = ReadingSession(
        id: 'ses-2',
        scheduleId: 'sch-other',
        sessionNumber: 1,
        startPosition: const ReadingPosition(page: 1),
        endPosition: const ReadingPosition(page: 2),
        startedAt: DateTime.now(),
        endedAt: DateTime.now(),
        durationSeconds: 100,
      );

      final result = schedule.applyReadingSession(foreignSession);
      expect(result.sessionCount, 0);
      expect(result.sessions.isEmpty, isTrue);
    });
  });
}

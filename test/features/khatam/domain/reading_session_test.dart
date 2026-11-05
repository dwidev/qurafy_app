import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_schedule.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_session.dart';

void main() {
  group('ReadingSession & SessionSummary Entities', () {
    final now = DateTime.now();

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
        page: 2,
        surah: 2,
        verse: 10,
        juz: 1,
        surahNameId: 'Al-Baqarah',
        surahNameArabic: 'البقرة',
      ),
      startedAt: now.subtract(const Duration(minutes: 10)),
      endedAt: now,
      duration: ReadingDuration(seconds: 600, minutes: 10, hours: 0.2),
    );

    test('calculates duration in minutes correctly', () {
      expect(session.durationMinutes, 10);
    });

    test('SessionSummary calculates total duration minutes correctly', () {
      const summary = SessionSummary(
        sessionCount: 2,
        totalDuration: ReadingDuration(seconds: 1080, minutes: 18, hours: 0.3),
        lastReadPosition: Position(
          page: 4,
          surah: 2,
          verse: 25,
          juz: 1,
          surahNameId: 'Al-Baqarah',
          surahNameArabic: 'البقرة',
        ),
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
        startPosition: const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
        endPosition: const Position(
          page: 8,
          surah: 2,
          verse: 56,
          juz: 1,
          surahNameId: 'Al-Baqarah',
          surahNameArabic: 'البقرة',
        ),
      );

      expect(scheduleWithoutSessions.resumePosition.verse, 1);
      expect(
        scheduleWithoutSessions.formattedResumeVerseRange,
        'Al-Fatihah 1 → Al-Baqarah 56',
      );

      // `sessionSummary` di `copyWith` bertipe `ValueGetter`: ringkasannya
      // dibangun saat dipakai, bukan saat argumennya disusun. `resumePosition`
      // diandalkan dari server — tidak dihitung lokal dari `lastReadPosition`.
      final scheduleWithSessions = scheduleWithoutSessions.copyWith(
        sessionSummary: () => const SessionSummary(
          sessionCount: 2,
          totalDuration: ReadingDuration(
            seconds: 1080,
            minutes: 18,
            hours: 0.3,
          ),
          lastReadPosition: Position(
            page: 4,
            surah: 2,
            verse: 25,
            juz: 1,
            surahNameId: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
          ),
          resumePosition: Position(
            page: 5,
            surah: 2,
            verse: 26,
            juz: 1,
            surahNameId: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
          ),
        ),
      );

      expect(scheduleWithSessions.resumePosition.surah, 2);
      expect(scheduleWithSessions.resumePosition.verse, 26);
      expect(scheduleWithSessions.resumePosition.page, 5);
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
        verse: 15,
        juz: 1,
        surahNameId: 'Al-Baqarah',
        surahNameArabic: 'البقرة',
      ),
      startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      endedAt: DateTime.now(),
      duration: ReadingDuration(seconds: 300, minutes: 5, hours: 0.1),
    );

    test(
      'totalSessionMinutes dibaca dari server, bukan dihitung dari sesi',
      () {
        // Server bilang 18 menit walau jumlah detik sesi tidak persis 1080 —
        // angka server yang menang.
        final fromServer = schedule.copyWith(
          sessionSummary: () => const SessionSummary(
            sessionCount: 2,
            totalDuration: ReadingDuration(
              seconds: 1080,
              minutes: 18,
              hours: 0.3,
            ),
          ),
          sessions: [session],
        );
        expect(fromServer.totalSessionMinutes, 18);
      },
    );

    test('tanpa sessionSummary, menit 0 — tidak menebak dari sesi', () {
      // Schedule tanpa ringkasan server tidak boleh mengarang menit dengan
      // membagi detik sendiri; angka 0 lebih jujur daripada angka beda.
      final noSummary = schedule.copyWith(sessions: [session]);
      expect(noSummary.sessionSummary, isNull);
      expect(noSummary.totalSessionMinutes, 0);
    });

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
        startPosition: const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
        endPosition: const Position(
          page: 2,
          surah: 2,
          verse: 10,
          juz: 1,
          surahNameId: 'Al-Baqarah',
          surahNameArabic: 'البقرة',
        ),
        startedAt: DateTime.now(),
        endedAt: DateTime.now(),
        duration: ReadingDuration(seconds: 100, minutes: 2, hours: 0.0),
      );

      final result = schedule.applyReadingSession(foreignSession);
      expect(result.sessionCount, 0);
      expect(result.sessions.isEmpty, isTrue);
    });
  });
}

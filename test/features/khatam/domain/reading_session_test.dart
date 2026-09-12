import 'package:flutter_test/flutter_test.dart';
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
  });
}

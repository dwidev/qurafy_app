import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/data/reading_duration_parser.dart';
import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/data/models/reading_session_model.dart';

void main() {
  group('khatam reading session — objek durasi', () {
    test('parses duration object dari wire', () {
      final model = ReadingSessionModel.fromJson({
        'sessionId': 's1',
        'scheduleId': 'sch1',
        'sessionNumber': 1,
        'startedAt': '2026-09-06T08:30:00Z',
        'endedAt': '2026-09-06T08:40:00Z',
        'duration': {'seconds': 600, 'minutes': 10, 'hours': 0.2},
      });
      expect(model.duration.seconds, 600);
      expect(model.durationMinutes, 10);
    });

    test('duration hilang (omitempty) → zero, bukan melempar', () {
      final model = ReadingSessionModel.fromJson({
        'sessionId': 's1',
        'scheduleId': 'sch1',
        'sessionNumber': 1,
        'startedAt': '2026-09-06T08:30:00Z',
        'endedAt': '2026-09-06T08:40:00Z',
      });
      expect(model.duration, ReadingDuration.zero);
      expect(model.durationMinutes, 0);
    });

    test('SessionSummary memakai totalDuration', () {
      final summary = SessionSummaryModel.fromJson({
        'sessionCount': 2,
        'totalDuration': {'seconds': 1080, 'minutes': 18, 'hours': 0.3},
      });
      expect(summary.totalDuration.seconds, 1080);
      expect(summary.totalDurationMinutes, 18);
    });

    test('toJson mengirim bentuk objek', () {
      final summary = SessionSummaryModel.fromJson({
        'sessionCount': 1,
        'totalDuration': {'seconds': 600, 'minutes': 10, 'hours': 0.2},
      });
      expect(summary.toJson()['totalDuration'], isA<Map<String, dynamic>>());
      expect(summary.toJson().containsKey('totalDurationSeconds'), isFalse);
    });

    test('menit tidak dibulatkan sendiri oleh klien', () {
      // 6 detik: server bilang 0 menit. Klien tidak boleh menaikkannya ke 1
      // lewat `.ceil()` seperti perilaku lama.
      final parsed = readingDurationFromJson({
        'seconds': 6,
        'minutes': 0,
        'hours': 0.0,
      });
      final model = ReadingSessionModel(
        id: 's',
        scheduleId: 'sch',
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
          page: 1,
          surah: 1,
          verse: 2,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
        startedAt: DateTime(2026, 9, 6),
        endedAt: DateTime(2026, 9, 6),
        duration: parsed,
      );
      expect(model.durationMinutes, 0);
      expect(model.duration.isNotEmpty, isTrue);
    });
  });
}

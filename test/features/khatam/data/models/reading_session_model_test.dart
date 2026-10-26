import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/reading_session_model.dart';

void main() {
  group('ReadingSessionModel & SessionSummaryModel', () {
    const jsonSession = {
      'id': 'ses-1',
      'scheduleId': 'sch-1',
      'sessionNumber': 1,
      'startPosition': {
        'page': 1,
        'surah': 1,
        'verse': 1,
        'juz': 1,
        'surahNameId': 'Al-Fatihah',
        'surahNameArabic': 'الفاتحة',
      },
      'endPosition': {
        'page': 2,
        'surah': 2,
        'verse': 10,
        'juz': 1,
        'surahNameId': 'Al-Baqarah',
        'surahNameArabic': 'البقرة',
      },
      'startedAt': '2026-09-06T08:30:00.000Z',
      'endedAt': '2026-09-06T08:40:00.000Z',
      'duration': { 'seconds': 600, 'minutes': 10, 'hours': 0.2 },
    };

    test('parses ReadingSessionModel from JSON correctly', () {
      final model = ReadingSessionModel.fromJson(jsonSession);

      expect(model.id, 'ses-1');
      expect(model.scheduleId, 'sch-1');
      expect(model.sessionNumber, 1);
      expect(model.startPosition.verse, 1);
      expect(model.endPosition.verse, 10);
      expect(model.duration.seconds, 600);
      expect(model.durationMinutes, 10);
    });

    test('parses SessionSummaryModel from JSON correctly', () {
      const jsonSummary = {
        'sessionCount': 2,
        'totalDuration': { 'seconds': 1080, 'minutes': 18, 'hours': 0.3 },
        'lastReadPosition': {
          'page': 4,
          'surah': 2,
          'verse': 25,
          'juz': 1,
          'surahNameId': 'Al-Baqarah',
          'surahNameArabic': 'البقرة',
        },
      };

      final model = SessionSummaryModel.fromJson(jsonSummary);

      expect(model.sessionCount, 2);
      expect(model.totalDuration.seconds, 1080);
      expect(model.totalDurationMinutes, 18);
      expect(model.lastReadPosition?.verse, 25);
    });
  });
}

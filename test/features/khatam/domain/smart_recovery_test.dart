import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_overview_model.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_progress_model.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_schedule_model.dart';

void main() {
  group('Smart Recovery Models & Serialization', () {
    test('KhatamProgressModel parses hasMissedSchedule & missedDaysCount', () {
      final json = {
        'dayNumber': 5,
        'totalDays': 30,
        'percentCompleted': 10,
        'daysRemaining': 25,
        'streak': 0,
        'exactDaysDone': 3,
        'hasMissedSchedule': true,
        'missedDaysCount': 2,
      };

      final model = KhatamProgressModel.fromJson(json);

      expect(model.hasMissedSchedule, isTrue);
      expect(model.missedDaysCount, 2);
      expect(model.streak, 0);

      final outJson = model.toJson();
      expect(outJson['hasMissedSchedule'], isTrue);
      expect(outJson['missedDaysCount'], 2);
    });

    test('KhatamScheduleModel parses isLocked, lockReason, verseCount & estimatedReading', () {
      final json = {
        'id': 'sch-1',
        'planId': 'plan-1',
        'dayNumber': 3,
        'scheduledDate': '2026-09-08T00:00:00.000Z',
        'startPosition': {'page': 10, 'surah': 2, 'verse': 60, 'juz': 1},
        'endPosition': {'page': 15, 'surah': 2, 'verse': 90, 'juz': 1},
        'verseCount': 31,
        'estimatedReading': '15m',
        'status': 'today',
        'isLocked': true,
        'lockReason': 'MISSED_SCHEDULE_NEEDS_RECOVERY',
      };

      final model = KhatamScheduleModel.fromJson(json);

      expect(model.isLocked, isTrue);
      expect(model.lockReason, 'MISSED_SCHEDULE_NEEDS_RECOVERY');
      expect(model.verseCount, 31);
      expect(model.estimatedReading, '15m');

      final outJson = model.toJson();
      expect(outJson['isLocked'], isTrue);
      expect(outJson['lockReason'], 'MISSED_SCHEDULE_NEEDS_RECOVERY');
      expect(outJson['verseCount'], 31);
      expect(outJson['estimatedReading'], '15m');
    });

    test('KhatamOverviewModel extracts smart recovery state from progress', () {
      final json = {
        'plan': {
          'id': 'plan-1',
          'name': 'Target Ramadhan',
          'startDate': '2026-09-01T00:00:00.000Z',
          'targetDate': '2026-10-01T00:00:00.000Z',
          'targetDays': 30,
          'status': 'active',
          'startPosition': {'page': 1},
          'endPosition': {'page': 604},
        },
        'progress': {
          'dayNumber': 4,
          'totalDays': 30,
          'percentCompleted': 10,
          'daysRemaining': 26,
          'streak': 0,
          'exactDaysDone': 2,
          'hasMissedSchedule': true,
          'missedDaysCount': 2,
        },
        'today': {
          'id': 'sch-today',
          'planId': 'plan-1',
          'dayNumber': 4,
          'scheduledDate': '2026-09-04T00:00:00.000Z',
          'startPosition': {'page': 20},
          'endPosition': {'page': 25},
          'status': 'today',
          'isLocked': true,
          'lockReason': 'MISSED_SCHEDULE_NEEDS_RECOVERY',
        },
      };

      final model = KhatamOverviewModel.fromJson(json);

      expect(model.hasMissedSchedule, isTrue);
      expect(model.missedDaysCount, 2);
      expect(model.todaySchedule?.isLocked, isTrue);
      expect(model.todaySchedule?.lockReason, 'MISSED_SCHEDULE_NEEDS_RECOVERY');
    });

    test('KhatamOverviewModel resolves readPages from lastReadPosition', () {
      final json = {
        'plan': {
          'id': 'plan-1',
          'name': 'Target Ramadhan',
          'startDate': '2026-09-01T00:00:00.000Z',
          'targetDate': '2026-10-01T00:00:00.000Z',
          'targetDays': 30,
          'status': 'active',
          'startPosition': {'page': 1},
          'endPosition': {'page': 604},
        },
        'progress': {
          'dayNumber': 4,
          'totalDays': 30,
          'percentCompleted': 10,
          'daysRemaining': 26,
          'streak': 0,
          'exactDaysDone': 2,
          'hasMissedSchedule': false,
          'missedDaysCount': 0,
        },
        'today': {
          'id': 'sch-today',
          'planId': 'plan-1',
          'dayNumber': 4,
          'scheduledDate': '2026-09-04T00:00:00.000Z',
          'startPosition': {'page': 20},
          'endPosition': {'page': 25},
          'status': 'today',
          'sessionSummary': {
            'sessionCount': 2,
            'totalDurationSeconds': 1080,
            'lastReadPosition': {'page': 22},
          },
        },
      };

      final model = KhatamOverviewModel.fromJson(json);

      expect(model.readPages, 22);
      expect(model.totalPages, 604);
    });

    test(
      'KhatamOverviewModel falls back to last completed schedule endPosition',
      () {
        final json = {
          'plan': {
            'id': 'plan-1',
            'name': 'Target Ramadhan',
            'startDate': '2026-09-01T00:00:00.000Z',
            'targetDate': '2026-10-01T00:00:00.000Z',
            'targetDays': 30,
            'status': 'active',
            'startPosition': {'page': 1},
            'endPosition': {'page': 604},
          },
          'progress': {
            'dayNumber': 4,
            'totalDays': 30,
            'percentCompleted': 10,
            'daysRemaining': 26,
            'streak': 0,
            'exactDaysDone': 2,
            'hasMissedSchedule': false,
            'missedDaysCount': 0,
          },
          'today': {
            'id': 'sch-today',
            'planId': 'plan-1',
            'dayNumber': 4,
            'scheduledDate': '2026-09-04T00:00:00.000Z',
            'startPosition': {'page': 20},
            'endPosition': {'page': 25},
            'status': 'today',
          },
          'schedules': [
            {
              'id': 'sch-1',
              'planId': 'plan-1',
              'dayNumber': 1,
              'scheduledDate': '2026-09-01T00:00:00.000Z',
              'startPosition': {'page': 1},
              'endPosition': {'page': 10},
              'status': 'completed',
            },
            {
              'id': 'sch-2',
              'planId': 'plan-1',
              'dayNumber': 2,
              'scheduledDate': '2026-09-02T00:00:00.000Z',
              'startPosition': {'page': 11},
              'endPosition': {'page': 19},
              'status': 'completed',
            },
          ],
        };

        final model = KhatamOverviewModel.fromJson(json);

        expect(model.readPages, 19);
      },
    );
  });
}

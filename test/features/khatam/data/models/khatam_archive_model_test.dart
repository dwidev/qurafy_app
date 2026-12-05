import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_archive_detail_model.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_archive_model.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_archive_pagination_model.dart';

void main() {
  final archiveJson = <String, dynamic>{
    'planId': 'plan-1',
    'title': 'Khatam Ramadhan',
    'startPosition': {
      'page': 1,
      'surah': 1,
      'verse': 1,
      'juz': 1,
      'surahNameId': 'Al-Fatihah',
      'surahNameArabic': 'الفاتحة',
    },
    'startSource': 'manual',
    'startDate': '2026-09-06',
    'completedAt': '2026-10-06T12:30:00Z',
    'totalDays': 30,
    'totalReading': {'seconds': 45000, 'minutes': 750, 'hours': 12.5},
    'pagesRead': 604,
    'startingSurah': {'number': 1, 'name': 'Al-Fatihah'},
    'adjustmentCount': null,
  };

  test(
    'parses archive date-only without UTC day shift and keeps null adjustment',
    () {
      final archive = KhatamArchiveModel.fromJson(archiveJson);

      expect(archive.startDate.year, 2026);
      expect(archive.startDate.month, 9);
      expect(archive.startDate.day, 6);
      expect(archive.startDate.isUtc, isFalse);
      expect(archive.adjustmentCount, isNull);
      expect(archive.startPosition.surahNameId, 'Al-Fatihah');
      expect(archive.startPosition.surahNameArabic, 'الفاتحة');
    },
  );

  test('tanggal rusak atau kosong jatuh ke epoch tanpa melempar', () {
    for (final raw in <Object?>[null, '', 'bukan-tanggal', 123]) {
      final archive = KhatamArchiveModel.fromJson({
        ...archiveJson,
        'startDate': raw,
        'completedAt': raw,
      });

      expect(archive.startDate, DateTime(1970, 1, 1), reason: '$raw');
      expect(
        archive.completedAt.isAtSameMomentAs(
          DateTime.fromMillisecondsSinceEpoch(0),
        ),
        isTrue,
        reason: '$raw',
      );
      expect(archive.planId, 'plan-1', reason: '$raw');
    }
  });

  test('parses list envelope with pagination and exact root data array', () {
    final pagination = KhatamArchivePaginationModel.fromJson({
      'data': [archiveJson],
      'pagination': {
        'page': 1,
        'limit': 10,
        'totalItems': 1,
        'totalPages': 1,
        'hasNextPage': false,
      },
    });

    expect(pagination.archives.single.planId, 'plan-1');
    expect(pagination.hasNextPage, isFalse);
  });

  test('parses detail wrapper and preserves nullable history fields', () {
    final detail = KhatamArchiveDetailModel.fromJson({
      'archive': archiveJson,
      'readingHistory': {
        'days': [
          {
            'scheduleId': 'schedule-1',
            'dayNumber': 1,
            'scheduledDate': '2026-09-06',
            'startPosition': {'page': 1, 'surah': 1, 'verse': 1, 'juz': 1},
            'endPosition': {'page': 21, 'surah': 2, 'verse': 141, 'juz': 1},
            'status': 'completed',
            'sessions': [
              {
                'sessionId': 'session-1',
                'sessionNumber': 1,
                'startPosition': {'page': 1, 'surah': 1, 'verse': 1, 'juz': 1},
                'endPosition': null,
                'startedAt': '2026-09-06T08:30:00Z',
                'endedAt': null,
                'duration': null,
              },
            ],
          },
          {
            'scheduleId': 'schedule-2',
            'dayNumber': 2,
            'scheduledDate': '2026-09-07',
            'startPosition': {'page': 22, 'surah': 2, 'verse': 142, 'juz': 2},
            'endPosition': null,
            'status': null,
            'sessions': [],
          },
        ],
      },
    });

    expect(detail.archive.planId, 'plan-1');
    expect(detail.readingDays, hasLength(2));
    expect(detail.readingDays.first.sessions.single.endPosition, isNull);
    expect(detail.readingDays.first.sessions.single.endedAt, isNull);
    expect(detail.readingDays.first.sessions.single.duration, isNull);
    expect(detail.readingDays.last.status, isNull);
    expect(detail.readingDays.last.sessions, isEmpty);
  });
}

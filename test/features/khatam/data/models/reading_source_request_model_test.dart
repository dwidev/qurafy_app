import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/requests/complete_schedule_request_model.dart';
import 'package:qurafy_app/features/khatam/data/models/requests/create_reading_session_request_model.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_source.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam_group/data/models/requests/create_group_reading_session_request_model.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

const _position = Position(
  page: 1,
  surah: 1,
  verse: 1,
  juz: 1,
  surahNameId: 'Al-Fatihah',
  surahNameArabic: 'الفاتحة',
);

void main() {
  group('readingSource pada request sesi baca', () {
    test('sesi personal default memakai app', () {
      final json = CreateReadingSessionRequestModel.fromDomain(
        CreateReadingSessionParams(
          scheduleId: 'sch-1',
          startPosition: _position,
          endPosition: _position,
          startedAt: DateTime.parse('2026-09-06T08:30:00Z'),
          endedAt: DateTime.parse('2026-09-06T08:40:00Z'),
          durationSeconds: 600,
        ),
      ).toJson();

      expect(json['readingSource'], 'app');
    });

    test('complete schedule mengirim physical', () {
      final json = CompleteScheduleRequestModel.fromDomain(
        CompleteScheduleParams(
          scheduleId: 'sch-1',
          endPosition: _position,
          endedAt: '2026-09-06T08:40:00Z',
          durationSeconds: 600,
          readingSource: ReadingSource.physical,
        ),
      ).toJson();

      expect(json['readingSource'], 'physical');
    });

    test('sesi grup mengirim physical', () {
      final json = CreateGroupReadingSessionRequestModel.fromDomain(
        CreateGroupReadingSessionParams(
          groupId: 'grp-1',
          slotId: 'slot-1',
          start: _position,
          startedAt: DateTime.parse('2026-09-06T08:30:00Z'),
          endedAt: DateTime.parse('2026-09-06T08:40:00Z'),
          durationSeconds: 600,
          readingSource: ReadingSource.physical,
        ),
      ).toJson();

      expect(json['readingSource'], 'physical');
    });
  });
}

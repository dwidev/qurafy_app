import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/complete_schedule_result_model.dart';
import 'package:qurafy_app/features/khatam/data/models/requests/reflection_request_model.dart';
import 'package:qurafy_app/features/khatam/data/models/schedule_reflection_model.dart';
import 'package:qurafy_app/features/khatam/domain/entities/schedule_reflection.dart';

void main() {
  group('ScheduleReflectionModel', () {
    const jsonReflection = {
      'id': 'ref-1',
      'scheduleId': 'sch-1',
      'feelingEmoji': '🤲',
      'feelingLabel': 'Tenang & Bersyukur',
      'encryptedContent': 'cipher-base64',
      'encryptionIv': 'iv-base64',
      'createdAt': '2026-09-06T08:40:00.000Z',
    };

    test('parses from JSON correctly', () {
      final model = ScheduleReflectionModel.fromJson(jsonReflection);

      expect(model.id, 'ref-1');
      expect(model.scheduleId, 'sch-1');
      expect(model.feelingEmoji, '🤲');
      expect(model.feelingLabel, 'Tenang & Bersyukur');
      expect(model.encryptedContent, 'cipher-base64');
      expect(model.encryptionIv, 'iv-base64');
      expect(model.createdAt, '2026-09-06T08:40:00.000Z');
    });

    test('toleran terhadap field yang hilang (fallback aman)', () {
      final model = ScheduleReflectionModel.fromJson(const {
        'feelingEmoji': '🤲',
        'feelingLabel': 'Tenang',
      });

      expect(model.id, isNull);
      expect(model.scheduleId, isNull);
      expect(model.encryptedContent, isNull);
      expect(model.encryptionIv, isNull);
      expect(model.createdAt, isNull);
    });

    test('toDomain memetakan createdAt ke DateTime', () {
      final domain = ScheduleReflectionModel.fromJson(jsonReflection)
          .toDomain();

      expect(domain, isA<ScheduleReflection>());
      expect(domain.id, 'ref-1');
      expect(domain.scheduleId, 'sch-1');
      expect(domain.feelingEmoji, '🤲');
      expect(domain.encryptedContent, 'cipher-base64');
      expect(domain.encryptionIv, 'iv-base64');
      expect(domain.createdAt, DateTime.parse('2026-09-06T08:40:00.000Z'));
    });

    test('toJson mengeluarkan field yang terisi saja', () {
      final model = ScheduleReflectionModel.fromJson(jsonReflection);
      final json = model.toJson();

      expect(json['id'], 'ref-1');
      expect(json['feelingEmoji'], '🤲');
      expect(json['encryptedContent'], 'cipher-base64');
      expect(json['createdAt'], '2026-09-06T08:40:00.000Z');

      // Field null tidak ikut terserialisasi.
      final sparse = ScheduleReflectionModel.fromJson(const {
        'feelingEmoji': '🤲',
        'feelingLabel': 'Tenang',
      }).toJson();
      expect(sparse.containsKey('id'), isFalse);
      expect(sparse.containsKey('encryptedContent'), isFalse);
    });
  });

  group('ReflectionRequestModel', () {
    test('fromDomain + toJson membawa feeling & teks terenkripsi', () {
      const domain = ScheduleReflection(
        feelingEmoji: '🤲',
        feelingLabel: 'Tenang',
        encryptedContent: 'cipher-base64',
        encryptionIv: 'iv-base64',
      );

      final model = ReflectionRequestModel.fromDomain(domain);
      final json = model.toJson();

      expect(json['feelingEmoji'], '🤲');
      expect(json['feelingLabel'], 'Tenang');
      expect(json['encryptedContent'], 'cipher-base64');
      expect(json['encryptionIv'], 'iv-base64');
    });

    test('toJson tanpa teks terenkripsi tak mengirim field null', () {
      const domain = ScheduleReflection(
        feelingEmoji: '🤲',
        feelingLabel: 'Tenang',
      );

      final json = ReflectionRequestModel.fromDomain(domain).toJson();

      expect(json.containsKey('encryptedContent'), isFalse);
      expect(json.containsKey('encryptionIv'), isFalse);
    });
  });

  group('CompleteScheduleResultModel', () {
    const jsonResult = {
      'scheduleId': 'sch-1',
      'status': 'completed',
      'isPlanCompleted': false,
      'progress': {
        'dayNumber': 6,
        'totalDays': 30,
        'percentCompleted': 20,
        'daysRemaining': 24,
        'streak': 6,
        'exactDaysDone': 6,
        'hasMissedSchedule': false,
        'missedDaysCount': 0,
      },
      'reflection': {
        'feelingEmoji': '🤲',
        'feelingLabel': 'Tenang & Bersyukur',
        'encryptedContent': 'cipher-base64',
        'encryptionIv': 'iv-base64',
      },
    };

    test('parses reflection dari respons complete schedule', () {
      final model = CompleteScheduleResultModel.fromJson(jsonResult);

      expect(model.scheduleId, 'sch-1');
      expect(model.status, 'completed');
      expect(model.reflection, isNotNull);
      expect(model.reflection!.feelingEmoji, '🤲');
      expect(model.reflection!.feelingLabel, 'Tenang & Bersyukur');
      expect(model.reflection!.encryptedContent, 'cipher-base64');
    });

    test('reflection null bila server tak mengirimnya', () {
      final model = CompleteScheduleResultModel.fromJson(const {
        'scheduleId': 'sch-1',
        'status': 'completed',
        'isPlanCompleted': false,
        'progress': <String, dynamic>{},
      });

      expect(model.reflection, isNull);
    });
  });
}

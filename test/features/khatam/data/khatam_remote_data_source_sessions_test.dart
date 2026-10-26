import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/features/khatam/data/datasources/khatam_remote_data_source.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';

class MockDioClient extends Mock implements DioClient {}

void main() {
  late MockDioClient mockClient;
  late KhatamRemoteDataSourceImpl dataSource;

  setUp(() {
    mockClient = MockDioClient();
    dataSource = KhatamRemoteDataSourceImpl(mockClient);
  });

  group('KhatamRemoteDataSource Reading Sessions API', () {
    test(
      'createReadingSession sends correct payload and parses response',
      () async {
        final responseData = {
          'code': '201',
          'message': 'success',
          'data': {
            'sessionId': 'ses-123',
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
              'page': 4,
              'surah': 2,
              'verse': 25,
              'juz': 1,
              'surahNameId': 'Al-Baqarah',
              'surahNameArabic': 'البقرة',
            },
            'startedAt': '2026-09-06T08:30:00Z',
            'endedAt': '2026-09-06T08:40:00Z',
            'duration': { 'seconds': 600, 'minutes': 10, 'hours': 0.2 },
            'createdAt': '2026-09-06T08:40:05Z',
          },
        };

        when(
          () => mockClient.post(
            '/api/v1/tracker/khatam/schedules/sch-1/sessions',
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => Response(
            data: responseData,
            statusCode: 201,
            requestOptions: RequestOptions(
              path: '/api/v1/tracker/khatam/schedules/sch-1/sessions',
            ),
          ),
        );

        final result = await dataSource.createReadingSession(
          CreateReadingSessionParams(
            scheduleId: 'sch-1',
            startPosition: const Position(
              page: 1,
              surah: 1,
              verse: 1,
              juz: 1,
              surahNameId: 'Al-Fatihah',
              surahNameArabic: 'الفاتحة',
            ),
            endPosition: const Position(
              page: 4,
              surah: 2,
              verse: 25,
              juz: 1,
              surahNameId: 'Al-Baqarah',
              surahNameArabic: 'البقرة',
            ),
            startedAt: DateTime.parse('2026-09-06T08:30:00Z'),
            endedAt: DateTime.parse('2026-09-06T08:40:00Z'),
            durationSeconds: 600,
          ),
        );

        expect(result.id, 'ses-123');
        expect(result.scheduleId, 'sch-1');
        expect(result.sessionNumber, 1);
        expect(result.duration.seconds, 600);
        expect(result.durationMinutes, 10);
        expect(result.endPosition.verse, 25);
      },
    );

    test(
      'getScheduleSessions fetches session list from API endpoint',
      () async {
        final responseData = {
          'code': '200',
          'message': 'success',
          'data': {
            'scheduleId': 'sch-1',
            'totalSessions': 2,
            'totalDurationSeconds': 1080,
            'sessions': [
              {
                'id': 'ses-1',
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
                'startedAt': '2026-09-06T08:30:00Z',
                'endedAt': '2026-09-06T08:40:00Z',
                'duration': { 'seconds': 600, 'minutes': 10, 'hours': 0.2 },
              },
              {
                'id': 'ses-2',
                'sessionNumber': 2,
                'startPosition': {
                  'page': 3,
                  'surah': 2,
                  'verse': 11,
                  'juz': 1,
                  'surahNameId': 'Al-Baqarah',
                  'surahNameArabic': 'البقرة',
                },
                'endPosition': {
                  'page': 4,
                  'surah': 2,
                  'verse': 25,
                  'juz': 1,
                  'surahNameId': 'Al-Baqarah',
                  'surahNameArabic': 'البقرة',
                },
                'startedAt': '2026-09-06T12:15:00Z',
                'endedAt': '2026-09-06T12:23:00Z',
                'duration': { 'seconds': 480, 'minutes': 8, 'hours': 0.1 },
              },
            ],
          },
        };

        when(
          () =>
              mockClient.get('/api/v1/tracker/khatam/schedules/sch-1/sessions'),
        ).thenAnswer(
          (_) async => Response(
            data: responseData,
            statusCode: 200,
            requestOptions: RequestOptions(
              path: '/api/v1/tracker/khatam/schedules/sch-1/sessions',
            ),
          ),
        );

        final sessions = await dataSource.getScheduleSessions('sch-1');

        expect(sessions.length, 2);
        expect(sessions.first.id, 'ses-1');
        expect(sessions.first.durationMinutes, 10);
        expect(sessions.last.id, 'ses-2');
        expect(sessions.last.durationMinutes, 8);
      },
    );
  });
}

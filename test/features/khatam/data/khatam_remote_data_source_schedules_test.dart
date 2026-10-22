import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/features/khatam/data/datasources/khatam_remote_data_source.dart';

class MockDioClient extends Mock implements DioClient {}

void main() {
  late MockDioClient mockClient;
  late KhatamRemoteDataSourceImpl dataSource;

  /// Query params yang diterima klien HTTP pada pemanggilan terakhir.
  late Map<String, dynamic> lastQuery;

  const schedulesPath = '/api/v1/tracker/khatam/plans/plan-1/schedules';

  final responseData = {
    'code': '200',
    'message': 'success',
    'data': <dynamic>[],
    'pagination': {
      'page': 1,
      'limit': 10,
      'totalItems': 0,
      'totalPages': 0,
      'hasNextPage': false,
    },
  };

  setUp(() {
    mockClient = MockDioClient();
    dataSource = KhatamRemoteDataSourceImpl(mockClient);
    lastQuery = {};

    when(
      () => mockClient.get(
        schedulesPath,
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((invocation) async {
      lastQuery = Map<String, dynamic>.from(
        invocation.namedArguments[#queryParameters] as Map,
      )..removeWhere((_, value) => value == null);
      return Response(
        data: responseData,
        statusCode: 200,
        requestOptions: RequestOptions(path: schedulesPath),
      );
    });
  });

  group('KhatamRemoteDataSource getPlanSchedules — query params (§3.9)', () {
    test('mengirim from=today saat diminta', () async {
      await dataSource.getPlanSchedules('plan-1', from: 'today');

      expect(lastQuery['from'], 'today');
      // `status=all` adalah nilai default, tidak boleh ikut terkirim.
      expect(lastQuery.containsKey('status'), isFalse);
      expect(lastQuery['page'], 1);
      expect(lastQuery['limit'], 10);
    });

    test('tanpa from berarti tanpa filter tanggal', () async {
      await dataSource.getPlanSchedules('plan-1');

      expect(lastQuery.containsKey('from'), isFalse);
    });

    test(
      'from kosong tidak dikirim — server menolak nilai selain today',
      () async {
        await dataSource.getPlanSchedules('plan-1', from: '');

        expect(lastQuery.containsKey('from'), isFalse);
      },
    );

    test('from dan status bisa dikirim bersamaan', () async {
      await dataSource.getPlanSchedules(
        'plan-1',
        status: 'upcoming',
        from: 'today',
      );

      expect(lastQuery['from'], 'today');
      expect(lastQuery['status'], 'upcoming');
    });
  });
}

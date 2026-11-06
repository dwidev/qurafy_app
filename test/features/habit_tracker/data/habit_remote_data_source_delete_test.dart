import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/dio_client.dart';
import 'package:qurafy_app/features/habit_tracker/data/datasources/habit_remote_data_source.dart';

class MockDioClient extends Mock implements DioClient {}

void main() {
  test('deleteHabit memanggil DELETE /api/v1/habits/:id (§12.8)', () async {
    final client = MockDioClient();
    final dataSource = HabitRemoteDataSourceImpl(client);

    when(() => client.delete(any())).thenAnswer(
      (_) async => Response<void>(
        statusCode: 204,
        requestOptions: RequestOptions(path: '/api/v1/habits/h-1'),
      ),
    );

    await dataSource.deleteHabit('h-1');

    verify(() => client.delete('/api/v1/habits/h-1')).called(1);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/khatam/data/datasources/khatam_remote_data_source.dart';
import 'package:qurafy_app/features/khatam/data/repositories/khatam_repository_impl.dart';
import 'package:qurafy_app/features/khatam/domain/services/khatam_widget_data_service.dart';

class MockKhatamRemoteDataSource extends Mock
    implements KhatamRemoteDataSource {}

class MockKhatamWidgetDataService extends Mock
    implements KhatamWidgetDataService {}

void main() {
  late MockKhatamRemoteDataSource remote;
  late MockKhatamWidgetDataService widgetData;
  late QurafyInMemoryCacheManager cache;
  late KhatamRepositoryImpl repository;

  const cacheKey = 'khatam:active-plan';
  const notFound = ServerException(
    message: 'No active khatam plan found.',
    code: 'KHATAM_PLAN_NOT_FOUND',
    statusCode: 404,
  );
  final matchesNotFound = isA<ServerException>().having(
    (error) => error.code,
    'code',
    'KHATAM_PLAN_NOT_FOUND',
  );

  setUp(() {
    remote = MockKhatamRemoteDataSource();
    widgetData = MockKhatamWidgetDataService();
    cache = QurafyInMemoryCacheManager();
    repository = KhatamRepositoryImpl(remote, widgetData, cache);
  });

  test('404 untuk plan id usang membersihkan cache lalu rethrow', () async {
    cache.put(cacheKey, 'stale-plan');
    when(() => remote.getPlanOverview('stale-plan')).thenThrow(notFound);

    await expectLater(repository.getPlanOverview(), throwsA(matchesNotFound));

    expect(cache.get<String>(cacheKey), isNull);
  });

  test('muat ulang setelah 404 tidak memanggil id usang lagi', () async {
    cache.put(cacheKey, 'stale-plan');
    when(() => remote.getPlanOverview('stale-plan')).thenThrow(notFound);

    await expectLater(repository.getPlanOverview(), throwsA(matchesNotFound));

    when(() => remote.getActivePlan()).thenAnswer((_) async => null);
    clearInteractions(remote);

    await expectLater(repository.getPlanOverview(), throwsA(matchesNotFound));

    verifyNever(() => remote.getPlanOverview('stale-plan'));
  });

  test('error lain tidak membersihkan cache plan aktif', () async {
    cache.put(cacheKey, 'active-plan');
    when(() => remote.getPlanOverview('active-plan')).thenThrow(
      const ServerException(
        message: 'Server rusak',
        code: 'SERVER_ERROR',
        statusCode: 500,
      ),
    );

    await expectLater(
      repository.getPlanOverview(),
      throwsA(isA<ServerException>()),
    );

    expect(cache.get<String>(cacheKey), 'active-plan');
  });
}

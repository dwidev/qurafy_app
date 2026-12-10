import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement_snapshot.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/resolve_entitlement_use_case.dart';

class _MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

const _pro = Entitlement(
  tier: SubscriptionTier.pro,
  status: SubscriptionStatus.active,
  features: ['analytics_history', 'archive_export'],
);

const _params = ResolveEntitlementParams('user-1');

CachedEntitlement _cache(
  Entitlement entitlement, {
  Duration age = Duration.zero,
}) {
  final cachedAt = DateTime.now().toUtc().subtract(age);
  return CachedEntitlement(
    entitlement: entitlement,
    cachedAt: cachedAt,
    freshUntil: cachedAt.add(const Duration(days: 1)),
  );
}

void main() {
  late _MockSubscriptionRepository repository;
  late ResolveEntitlementUseCase useCase;

  setUpAll(() {
    registerFallbackValue(Entitlement.free);
  });

  Future<EntitlementOutcome> resolve({bool force = false}) async {
    final result = await useCase(
      ResolveEntitlementParams('user-1', force: force),
    );
    return result.getOrElse(
      (failure) => EntitlementOutcome.failure(failure.message),
    );
  }

  setUp(() {
    repository = _MockSubscriptionRepository();
    useCase = ResolveEntitlementUseCase(repository);

    // Default: tidak ada cache, penulisan cache berhasil, server menjawab Pro.
    when(() => repository.cachedEntitlementUserIds())
        .thenAnswer((_) async => <String>[]);
    when(() => repository.readCachedEntitlements(any()))
        .thenAnswer((_) async => null);
    when(() => repository.getEntitlements())
        .thenAnswer((_) async => const EntitlementSnapshot(entitlement: _pro));
    when(() => repository.cacheEntitlements(any(), any()))
        .thenAnswer((_) async {});
    when(() => repository.clearCachedEntitlements(any()))
        .thenAnswer((_) async {});
  });

  group('cache segar', () {
    test('dipakai apa adanya tanpa memanggil server', () async {
      when(() => repository.readCachedEntitlements('user-1'))
          .thenAnswer((_) async => _cache(_pro));

      final outcome = await resolve();

      expect(outcome.entitlement, _pro);
      expect(outcome.isStale, false);
      expect(outcome.newlyUnlocked, isEmpty);
      verifyNever(() => repository.getEntitlements());
    });
  });

  group('cache basi atau kosong', () {
    test('server ditanya dan hasilnya ditulis ke cache', () async {
      when(() => repository.readCachedEntitlements('user-1'))
          .thenAnswer((_) async => _cache(_pro, age: const Duration(days: 9)));

      final outcome = await resolve();

      expect(outcome.entitlement, _pro);
      verify(() => repository.getEntitlements()).called(1);
      verify(() => repository.cacheEntitlements('user-1', _pro)).called(1);
    });

    test('kegagalan menulis cache tidak menggagalkan hasil', () async {
      when(() => repository.cacheEntitlements(any(), any()))
          .thenThrow(const CacheException(message: 'disk full'));

      final outcome = await resolve();

      // Cache adalah optimasi tampilan: data server sudah benar adanya.
      expect(outcome.entitlement, _pro);
      expect(outcome.message, isNull);
    });
  });

  group('force', () {
    test('tidak membaca cache walau masih segar', () async {
      when(() => repository.readCachedEntitlements('user-1'))
          .thenAnswer((_) async => _cache(Entitlement.free));

      final outcome = await resolve(force: true);

      expect(outcome.entitlement, _pro, reason: 'server yang menentukan');
      verify(() => repository.getEntitlements()).called(1);
      verifyNever(() => repository.readCachedEntitlements(any()));
      verifyNever(() => repository.cachedEntitlementUserIds());
    });

    test('hasil server tetap ditulis ke cache', () async {
      await resolve(force: true);

      verify(() => repository.cacheEntitlements('user-1', _pro)).called(1);
    });

    test('server gagal: tidak ada snapshot cache yang dikembalikan', () async {
      when(() => repository.readCachedEntitlements('user-1'))
          .thenAnswer((_) async => _cache(_pro));
      when(() => repository.getEntitlements())
          .thenThrow(const NetworkException(message: 'offline'));

      final outcome = await resolve(force: true);

      expect(outcome.entitlement, isNull);
      expect(outcome.message, isNotNull);
    });
  });

  group('server gagal dihubungi', () {
    test('mempertahankan snapshot cache lama, ditandai basi', () async {
      final previous = _cache(Entitlement.free, age: const Duration(days: 9));
      when(() => repository.readCachedEntitlements('user-1'))
          .thenAnswer((_) async => previous);
      when(() => repository.getEntitlements())
          .thenThrow(const NetworkException(message: 'offline'));

      final outcome = await resolve();

      expect(outcome.entitlement, Entitlement.free);
      expect(outcome.isStale, true);
      expect(outcome.message, isNotNull);
    });

    test('tanpa cache sama sekali: tidak ada entitlement', () async {
      when(() => repository.getEntitlements()).thenThrow(
        const ServerException(
          message: 'Server error',
          code: 'INTERNAL_ERROR',
          statusCode: 500,
        ),
      );

      final outcome = await resolve();

      expect(outcome.entitlement, isNull);
      expect(outcome.message, contains('Server error'));
      verifyNever(() => repository.cacheEntitlements(any(), any()));
    });
  });

  group('lencana dari server', () {
    test('newlyUnlocked ikut pada hasil fetch live', () async {
      when(() => repository.getEntitlements()).thenAnswer(
        (_) async => const EntitlementSnapshot(
          entitlement: _pro,
          newlyUnlocked: ['first_pro_member', 'mystery_code'],
        ),
      );

      final outcome = await resolve(force: true);

      expect(outcome.newlyUnlocked, ['first_pro_member', 'mystery_code']);
    });

    test('hasil cache basi tidak membawa newlyUnlocked', () async {
      when(() => repository.readCachedEntitlements('user-1'))
          .thenAnswer((_) async => _cache(_pro, age: const Duration(days: 9)));
      when(() => repository.getEntitlements())
          .thenThrow(const NetworkException(message: 'offline'));

      final outcome = await resolve();

      expect(outcome.isStale, true);
      expect(outcome.newlyUnlocked, isEmpty);
    });
  });

  group('pembersihan cache akun lain', () {
    test('membuang semua cache selain pengguna aktif', () async {
      when(() => repository.cachedEntitlementUserIds())
          .thenAnswer((_) async => ['user-1', 'user-lama', 'user-lain']);

      await useCase(_params);

      verifyNever(() => repository.clearCachedEntitlements('user-1'));
      verify(() => repository.clearCachedEntitlements('user-lama')).called(1);
      verify(() => repository.clearCachedEntitlements('user-lain')).called(1);
    });

    test(
      'kegagalan membaca cache tidak menggagalkan permintaan server',
      () async {
        when(() => repository.cachedEntitlementUserIds())
            .thenThrow(const CacheException(message: 'storage error'));
        when(() => repository.readCachedEntitlements(any()))
            .thenThrow(const CacheException(message: 'storage error'));

        final outcome = await resolve();

        expect(outcome.entitlement, _pro);
        verify(() => repository.getEntitlements()).called(1);
      },
    );
  });
}

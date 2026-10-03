import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/entitlement.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/get_entitlements_use_case.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

void main() {
  late MockSubscriptionRepository mockRepository;
  late GetEntitlementsUseCase useCase;

  setUp(() {
    mockRepository = MockSubscriptionRepository();
    useCase = GetEntitlementsUseCase(mockRepository);
  });

  test('returns Entitlement from repository on success', () async {
    const expectedEntitlement = Entitlement(
      tier: SubscriptionTier.pro,
      status: SubscriptionStatus.active,
      expiresAt: null,
      cancelAtPeriodEnd: false,
      features: ['analytics_history', 'archive_export'],
    );

    when(() => mockRepository.getEntitlements())
        .thenAnswer((_) async => expectedEntitlement);

    final result = await useCase(const NoParams());

    expect(result.isRight(), true);
    result.fold(
      (failure) => fail('Expected Right but got Left: $failure'),
      (entitlement) => expect(entitlement, equals(expectedEntitlement)),
    );
    verify(() => mockRepository.getEntitlements()).called(1);
  });

  test(
    'returns ServerFailure when repository throws ServerException',
    () async {
      when(() => mockRepository.getEntitlements()).thenThrow(
        const ServerException(
          message: 'Server error',
          code: 'INTERNAL_ERROR',
          statusCode: 500,
        ),
      );

      final result = await useCase(const NoParams());

      expect(result.isLeft(), true);
      result.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect(failure.message, 'Server error');
        expect(failure.code, 'INTERNAL_ERROR');
        expect((failure as ServerFailure).statusCode, 500);
      }, (entitlement) => fail('Expected Left but got Right: $entitlement'));
    },
  );

  test(
    'returns UnauthorizedFailure when repository throws UnauthorizedException',
    () async {
      when(() => mockRepository.getEntitlements()).thenThrow(
        const UnauthorizedException(
          message: 'Unauthorized',
          code: 'UNAUTHORIZED',
        ),
      );

      final result = await useCase(const NoParams());

      expect(result.isLeft(), true);
      result.fold((failure) {
        expect(failure, isA<UnauthorizedFailure>());
        expect(failure.code, 'UNAUTHORIZED');
      }, (entitlement) => fail('Expected Left but got Right: $entitlement'));
    },
  );
}

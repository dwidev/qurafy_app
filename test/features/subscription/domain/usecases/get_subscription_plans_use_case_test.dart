import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/get_subscription_plans_use_case.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

SubscriptionPlan plan({
  required String id,
  required int sortOrder,
  bool free = false,
}) => SubscriptionPlan(
  id: id,
  tier: free ? 'free' : 'pro',
  displayName: id,
  sortOrder: sortOrder,
);

void main() {
  late MockSubscriptionRepository mockRepository;
  late GetSubscriptionPlansUseCase useCase;

  setUp(() {
    mockRepository = MockSubscriptionRepository();
    useCase = GetSubscriptionPlansUseCase(mockRepository);
  });

  test('returns plans from repository', () async {
    final expected = [
      plan(id: 'free', sortOrder: 0, free: true),
      plan(id: 'pro_monthly', sortOrder: 1),
    ];
    when(() => mockRepository.getPlans()).thenAnswer((_) async => expected);

    final result = await useCase(const NoParams());

    expect(result.isRight(), true);
    result.fold(
      (failure) => fail('Expected Right but got Left: $failure'),
      (plans) => expect(plans, equals(expected)),
    );
  });

  test('orders plans by sortOrder, not by server arrival order', () async {
    when(() => mockRepository.getPlans()).thenAnswer(
      (_) async => [
        plan(id: 'pro_yearly', sortOrder: 2),
        plan(id: 'free', sortOrder: 0, free: true),
        plan(id: 'pro_monthly', sortOrder: 1),
      ],
    );

    final result = await useCase(const NoParams());

    result.fold((failure) => fail('Expected Right but got Left: $failure'), (
      plans,
    ) {
      expect(plans.map((p) => p.id), ['free', 'pro_monthly', 'pro_yearly']);
    });
  });

  test('breaks ties in sortOrder by id so order is deterministic', () async {
    when(() => mockRepository.getPlans()).thenAnswer(
      (_) async => [
        plan(id: 'pro_yearly', sortOrder: 1),
        plan(id: 'pro_monthly', sortOrder: 1),
      ],
    );

    final result = await useCase(const NoParams());

    result.fold((failure) => fail('Expected Right but got Left: $failure'), (
      plans,
    ) {
      expect(plans.map((p) => p.id), ['pro_monthly', 'pro_yearly']);
    });
  });

  test(
    'returns ServerFailure when repository throws ServerException',
    () async {
      when(() => mockRepository.getPlans()).thenThrow(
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
      }, (plans) => fail('Expected Left but got Right: $plans'));
    },
  );

  test(
    'returns UnauthorizedFailure when repository throws UnauthorizedException',
    () async {
      when(() => mockRepository.getPlans()).thenThrow(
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
      }, (plans) => fail('Expected Left but got Right: $plans'));
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_plan.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/get_subscription_plans_use_case.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_cubit.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/subscription_plans_state.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

void main() {
  late MockSubscriptionRepository mockRepository;
  late SubscriptionPlansCubit cubit;

  const freePlan = SubscriptionPlan(
    id: 'free',
    tier: 'free',
    displayName: 'Gratis',
  );
  const proPlan = SubscriptionPlan(
    id: 'pro_monthly',
    tier: 'pro',
    displayName: 'Qurafy Pro Bulanan',
    billingPeriod: BillingPeriod.monthly,
    sortOrder: 1,
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockRepository = MockSubscriptionRepository();
    cubit = SubscriptionPlansCubit(GetSubscriptionPlansUseCase(mockRepository));
  });

  tearDown(() => cubit.close());

  test('starts in Initial state', () {
    expect(cubit.state, isA<SubscriptionPlansInitial>());
  });

  test('load emits Loading then Loaded with plans', () async {
    when(() => mockRepository.getPlans())
        .thenAnswer((_) async => [freePlan, proPlan]);

    final states = <SubscriptionPlansState>[];
    final sub = cubit.stream.listen(states.add);

    await cubit.load('id');
    await sub.cancel();

    expect(states.first, isA<SubscriptionPlansLoading>());
    final loaded = cubit.state as SubscriptionPlansLoaded;
    expect(loaded.plans, hasLength(2));
    expect(loaded.isEmpty, isFalse);
    expect(loaded.plans.first.id, 'free');
  });

  test('empty catalog is Loaded but empty, not Error', () async {
    when(() => mockRepository.getPlans()).thenAnswer((_) async => []);

    await cubit.load('id');

    final state = cubit.state;
    expect(state, isA<SubscriptionPlansLoaded>());
    expect((state as SubscriptionPlansLoaded).isEmpty, isTrue);
  });

  test('failure emits Error carrying the server message', () async {
    when(() => mockRepository.getPlans()).thenThrow(
      const ServerException(
        message: 'Server sedang sibuk',
        code: 'INTERNAL_ERROR',
        statusCode: 500,
      ),
    );

    await cubit.load('id');

    final state = cubit.state;
    expect(state, isA<SubscriptionPlansError>());
    expect((state as SubscriptionPlansError).message, 'Server sedang sibuk');
  });

  test('retry after failure can reach Loaded', () async {
    when(() => mockRepository.getPlans()).thenThrow(
      const ServerException(
        message: 'Server error',
        code: 'INTERNAL_ERROR',
        statusCode: 500,
      ),
    );

    await cubit.load('id');
    expect(cubit.state, isA<SubscriptionPlansError>());

    when(() => mockRepository.getPlans())
        .thenAnswer((_) async => [freePlan, proPlan]);

    await cubit.load('id');
    expect(cubit.state, isA<SubscriptionPlansLoaded>());
  });
}

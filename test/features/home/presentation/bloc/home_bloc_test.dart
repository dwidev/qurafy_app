import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/error/failures.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_event.dart';
import 'package:qurafy_app/features/home/presentation/bloc/home_state.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_active_khatam_plan_use_case.dart';

class MockGetActiveKhatamPlanUseCase extends Mock
    implements GetActiveKhatamPlanUseCase {}

void main() {
  late MockGetActiveKhatamPlanUseCase mockGetActivePlan;
  late HomeBloc homeBloc;

  setUp(() {
    mockGetActivePlan = MockGetActiveKhatamPlanUseCase();
    homeBloc = HomeBloc(mockGetActivePlan);
  });

  tearDown(() {
    homeBloc.close();
  });

  final testPlan = KhatamPlan(
    id: 'plan-1',
    userId: 'user-1',
    name: 'Khatam Ramadhan',
    startPosition: const ReadingPosition(page: 1),
    startDate: DateTime(2026, 9, 6),
    targetDate: DateTime(2026, 10, 6),
    status: 'active',
  );

  group('HomeBloc', () {
    test('initial state is HomeInitial', () {
      expect(homeBloc.state, const HomeInitial());
    });

    blocTest<HomeBloc, HomeState>(
      'emits [HomeLoading, HomeLoaded] when active plan exists',
      build: () {
        when(() => mockGetActivePlan(false)).thenAnswer(
          (_) async =>
              Right((plan: testPlan, currentSchedule: null, overview: null)),
        );
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent()),
      expect: () => [
        const HomeLoading(),
        HomeLoaded(plan: testPlan, currentSchedule: null, overview: null),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'emits [HomeLoading, HomeEmpty] when no active plan exists',
      build: () {
        when(() => mockGetActivePlan(false))
            .thenAnswer((_) async => const Right(null));
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent()),
      expect: () => [const HomeLoading(), const HomeEmpty()],
    );

    blocTest<HomeBloc, HomeState>(
      'emits [HomeLoading, HomeError] when failure occurs',
      build: () {
        when(() => mockGetActivePlan(true)).thenAnswer(
          (_) async => const Left(ServerFailure(message: 'Network Error')),
        );
        return homeBloc;
      },
      act: (bloc) => bloc.add(const LoadHomeDataEvent(forceRefresh: true)),
      expect: () => [const HomeLoading(), const HomeError('Network Error')],
    );
  });
}

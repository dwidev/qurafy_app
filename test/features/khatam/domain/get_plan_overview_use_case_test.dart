import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_plan_overview_use_case.dart';

class MockKhatamRepository extends Mock implements KhatamRepository {}

void main() {
  late MockKhatamRepository mockRepository;
  late GetPlanOverviewUseCase useCase;

  setUp(() {
    mockRepository = MockKhatamRepository();
    useCase = GetPlanOverviewUseCase(mockRepository);
  });

  const testOverview = KhatamOverview(
    totalDays: 30,
    completedDays: 0,
    missedDays: 0,
    remainingDays: 30,
    currentDay: 1,
    totalPages: 604,
    readPages: 0,
    progressPercentage: 0.0,
    status: 'active',
    streakDays: 0,
  );

  test(
    'GetPlanOverviewUseCase calls repository getPlanOverview with params',
    () async {
      when(() => mockRepository.getPlanOverview('plan-1', forceRefresh: false))
          .thenAnswer((_) async => testOverview);

      final result = await useCase(const GetPlanOverviewParams('plan-1'));

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('Should succeed'), (data) {
        expect(data.totalDays, 30);
        expect(data.status, 'active');
      });
      verify(
        () => mockRepository.getPlanOverview('plan-1', forceRefresh: false),
      ).called(1);
    },
  );
}

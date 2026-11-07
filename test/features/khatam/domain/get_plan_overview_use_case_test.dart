import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/domain/services/khatam_widget_data_service.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_plan_overview_use_case.dart';

class MockKhatamRepository extends Mock implements KhatamRepository {}

class MockKhatamWidgetDataService extends Mock
    implements KhatamWidgetDataService {}

void main() {
  late MockKhatamRepository mockRepository;
  late MockKhatamWidgetDataService mockWidgetData;
  late GetPlanOverviewUseCase useCase;

  setUp(() {
    mockRepository = MockKhatamRepository();
    mockWidgetData = MockKhatamWidgetDataService();
    useCase = GetPlanOverviewUseCase(mockRepository, mockWidgetData);

    when(() => mockWidgetData.sync(any())).thenAnswer((_) async {});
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

  test('GetPlanOverviewUseCase calls repository getPlanOverview with optional planId', () async {
    when(() => mockRepository.getPlanOverview(planId: 'plan-1'))
        .thenAnswer((_) async => testOverview);

    final result = await useCase('plan-1');

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('Should succeed'), (data) {
      expect(data.totalDays, 30);
      expect(data.status, 'active');
    });
    verify(() => mockRepository.getPlanOverview(planId: 'plan-1')).called(1);
  });

  test('syncs widget with the loaded overview', () async {
    when(() => mockRepository.getPlanOverview(planId: 'plan-1'))
        .thenAnswer((_) async => testOverview);

    await useCase('plan-1');

    verify(() => mockWidgetData.sync(testOverview)).called(1);
  });
}

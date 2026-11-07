import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/security/reflection_cipher_service.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/domain/services/khatam_widget_data_service.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/cancel_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/complete_schedule_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/create_khatam_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_active_khatam_plan_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/regenerate_plan_use_case.dart';

class MockKhatamRepository extends Mock implements KhatamRepository {}

class MockReflectionCipherService extends Mock
    implements ReflectionCipherService {}

class MockGetCurrentUserUseCase extends Mock implements GetCurrentUserUseCase {}

class MockKhatamWidgetDataService extends Mock
    implements KhatamWidgetDataService {}

void main() {
  late MockKhatamRepository mockRepository;
  late MockReflectionCipherService mockCipherService;
  late MockGetCurrentUserUseCase mockGetCurrentUser;
  late MockKhatamWidgetDataService mockWidgetData;
  late GetActiveKhatamPlanUseCase getActivePlanUseCase;
  late CreateKhatamPlanUseCase createPlanUseCase;
  late CompleteScheduleUseCase completeScheduleUseCase;
  late RegeneratePlanUseCase regeneratePlanUseCase;
  late CancelPlanUseCase cancelPlanUseCase;

  setUpAll(() {
    registerFallbackValue(
      const CreatePlanParams(
        name: 'Test Plan',
        startDate: '2026-09-06',
        targetDate: '2026-10-06',
        startPosition: Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
      ),
    );
    registerFallbackValue(
      const CompleteScheduleParams(
        scheduleId: 's1',
        endPosition: Position(
          page: 20,
          surah: 2,
          verse: 141,
          juz: 1,
          surahNameId: 'Al-Baqarah',
          surahNameArabic: 'البقرة',
        ),
        endedAt: '2026-09-06T12:00:00Z',
        durationSeconds: 900,
        requestId: 'req-1',
      ),
    );
  });

  setUp(() {
    mockRepository = MockKhatamRepository();
    mockCipherService = MockReflectionCipherService();
    mockGetCurrentUser = MockGetCurrentUserUseCase();
    mockWidgetData = MockKhatamWidgetDataService();
    when(() => mockWidgetData.clear()).thenAnswer((_) async {});
    getActivePlanUseCase = GetActiveKhatamPlanUseCase(mockRepository);
    createPlanUseCase = CreateKhatamPlanUseCase(mockRepository);
    // Usecase penyelesaian jadwal ikut membawa enkripsi refleksi dan pembacaan
    // user aktif, jadi tiga dependensinya disuntik walau tes di sini hanya
    // menyentuh aturan batas halaman.
    completeScheduleUseCase = CompleteScheduleUseCase(
      mockRepository,
      mockCipherService,
      mockGetCurrentUser,
    );
    regeneratePlanUseCase = RegeneratePlanUseCase(mockRepository);
    cancelPlanUseCase = CancelPlanUseCase(mockRepository, mockWidgetData);
  });

  group('Khatam Plan Domain Business Rules', () {
    final testPlan = KhatamPlan(
      id: 'plan-1',
      userId: 'user-1',
      name: 'Khatam Ramadhan',
      startPosition: const Position(
        page: 1,
        surah: 1,
        verse: 1,
        juz: 1,
        surahNameId: 'Al-Fatihah',
        surahNameArabic: 'الفاتحة',
      ),
      startDate: DateTime(2026, 9, 6),
      targetDate: DateTime(2026, 10, 6),
      status: 'active',
    );

    test(
      'Rule 1: Returns active plan data when user has an active plan',
      () async {
        when(
          () => mockRepository.getActivePlan(
            forceRefresh: any(named: 'forceRefresh'),
          ),
        ).thenAnswer(
          (_) async => (plan: testPlan, currentSchedule: null, progress: null),
        );

        final result = await getActivePlanUseCase(false);

        expect(result.isRight(), isTrue);
        result.fold((failure) => fail('Should succeed'), (data) {
          expect(data, isNotNull);
          expect(data!.plan.id, 'plan-1');
          expect(data.plan.isActive, isTrue);
        });
        verify(() => mockRepository.getActivePlan(forceRefresh: false))
            .called(1);
      },
    );

    test('Rule 1 (Conflict): Fails when user already has an active plan (409 Conflict)', () async {
      when(() => mockRepository.createPlan(any())).thenThrow(
        const ServerException(
          statusCode: 409,
          code: 'KHATAM_PLAN_ALREADY_ACTIVE',
          message: 'User already has an active khatam plan',
        ),
      );

      final result = await createPlanUseCase(
        const CreatePlanParams(
          name: 'Plan Baru',
          startDate: '2026-09-06',
          targetDate: '2026-10-06',
          startPosition: Position(
            page: 1,
            surah: 1,
            verse: 1,
            juz: 1,
            surahNameId: 'Al-Fatihah',
            surahNameArabic: 'الفاتحة',
          ),
        ),
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect((failure as ServerFailure).statusCode, 409);
        expect(failure.code, 'KHATAM_PLAN_ALREADY_ACTIVE');
      }, (_) => fail('Should return ServerFailure'));
    });

    test('Rule 2 (Boundary Check): Fails if endPosition page is out of bounds (< 1 or > 604)', () async {
      final result = await completeScheduleUseCase(
        const CompleteScheduleWithReflectionParams(
          scheduleId: 's1',
          endPosition: Position(
            page: 700,
            surah: 2,
            verse: 286,
            juz: 30,
            surahNameId: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
          ),
          durationSeconds: 600,
          requestId: 'req-1',
        ),
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect(failure.message, contains('1-604'));
      }, (_) => fail('Should fail validation'));
      verifyNever(() => mockRepository.completeSchedule(any()));
    });

    test('Rule 2 (Success): Completes schedule within valid boundary and returns CompleteScheduleResult', () async {
      const mockResult = CompleteScheduleResult(
        scheduleId: 's1',
        status: 'completed',
        isPlanCompleted: false,
        progress: KhatamProgress(
          dayNumber: 1,
          totalDays: 30,
          percentCompleted: 3,
          daysRemaining: 29,
          streak: 1,
          exactDaysDone: 1,
        ),
      );

      when(() => mockRepository.completeSchedule(any()))
          .thenAnswer((_) async => mockResult);

      final result = await completeScheduleUseCase(
        const CompleteScheduleWithReflectionParams(
          scheduleId: 's1',
          endPosition: Position(
            page: 20,
            surah: 2,
            verse: 141,
            juz: 1,
            surahNameId: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
          ),
          durationSeconds: 600,
          requestId: 'req-1',
        ),
      );

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('Should succeed'), (data) {
        expect(data.scheduleId, 's1');
        expect(data.status, 'completed');
        expect(data.progress.exactDaysDone, 1);
      });
      verify(() => mockRepository.completeSchedule(any())).called(1);
    });

    test('Rule 4: Regenerating plan adjusts targetDate without failing repository contract', () async {
      final updatedPlan = KhatamPlan(
        id: 'plan-1',
        userId: 'user-1',
        name: 'Khatam Ramadhan',
        startPosition: const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
        startDate: DateTime(2026, 9, 6),
        targetDate: DateTime(2026, 10, 20),
        status: 'active',
      );

      when(
        () => mockRepository.regeneratePlan(
          'plan-1',
          '2026-10-20',
          'target_change',
        ),
      ).thenAnswer((_) async => updatedPlan);

      final result = await regeneratePlanUseCase(
        const RegeneratePlanParams(
          planId: 'plan-1',
          targetDate: '2026-10-20',
          operation: 'target_change',
        ),
      );

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('Should succeed'), (plan) {
        expect(plan.targetDate, DateTime(2026, 10, 20));
      });
      verify(
        () => mockRepository.regeneratePlan(
          'plan-1',
          '2026-10-20',
          'target_change',
        ),
      ).called(1);
    });

    test('Cancel Plan: Calls repository cancelPlan with planId', () async {
      when(() => mockRepository.cancelPlan('plan-1')).thenAnswer((_) async {});

      final result = await cancelPlanUseCase('plan-1');

      expect(result.isRight(), isTrue);
      verify(() => mockRepository.cancelPlan('plan-1')).called(1);
      verify(() => mockWidgetData.clear()).called(1);
    });
  });
}

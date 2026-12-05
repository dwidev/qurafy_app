import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/khatam/domain/entities/complete_schedule_result.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_progress.dart';
import 'package:qurafy_app/features/khatam/domain/entities/schedule_reflection.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/complete_schedule_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/create_reading_session_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_today_schedule_use_case.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_state.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

class MockGetTodayScheduleUseCase extends Mock
    implements GetTodayScheduleUseCase {}

class MockCompleteScheduleUseCase extends Mock
    implements CompleteScheduleUseCase {}

class MockCreateReadingSessionUseCase extends Mock
    implements CreateReadingSessionUseCase {}

void main() {
  late MockGetTodayScheduleUseCase getTodaySchedule;
  late MockCompleteScheduleUseCase completeSchedule;
  late MockCreateReadingSessionUseCase createReadingSession;
  late TodayScheduleBloc bloc;

  setUpAll(() {
    registerFallbackValue(
      const CompleteScheduleWithReflectionParams(
        scheduleId: '',
        endPosition: Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: '',
          surahNameArabic: '',
        ),
        durationSeconds: 0,
      ),
    );
  });

  setUp(() {
    getTodaySchedule = MockGetTodayScheduleUseCase();
    completeSchedule = MockCompleteScheduleUseCase();
    createReadingSession = MockCreateReadingSessionUseCase();
    bloc = TodayScheduleBloc(
      getTodaySchedule,
      completeSchedule,
      createReadingSession,
    );
  });

  tearDown(() => bloc.close());

  const progress = KhatamProgress(
    dayNumber: 6,
    totalDays: 30,
    percentCompleted: 20,
    daysRemaining: 24,
    streak: 6,
    exactDaysDone: 6,
  );

  const reflectionResult = CompleteScheduleResult(
    scheduleId: 'sch-1',
    status: 'completed',
    isPlanCompleted: false,
    progress: progress,
    reflection: ScheduleReflection(
      feelingEmoji: '🤲',
      feelingLabel: 'Tenang & Bersyukur',
      encryptedContent: 'cipher-base64',
      encryptionIv: 'iv-base64',
    ),
  );

  const params = CompleteScheduleWithReflectionParams(
    scheduleId: 'sch-1',
    endPosition: Position(
      page: 10,
      surah: 2,
      verse: 40,
      juz: 1,
      surahNameId: 'Al-Baqarah',
      surahNameArabic: 'البقرة',
    ),
    durationSeconds: 600,
    feelingEmoji: '🤲',
    feelingLabel: 'Tenang & Bersyukur',
    plainReflectionText: 'Alhamdulillah tenang.',
    userId: 'u-1',
  );

  blocTest<TodayScheduleBloc, TodayScheduleState>(
    'complete dengan refleksi memancarkan sukses berisi reflection',
    build: () {
      when(() => completeSchedule.call(any()))
          .thenAnswer((_) async => const Right(reflectionResult));
      return bloc;
    },
    act: (bloc) => bloc.add(CompleteTodayScheduleEvent(params, language: 'id')),
    expect: () => const [
      TodayScheduleLoading(),
      TodayScheduleCompleteSuccess(reflectionResult),
    ],
    verify: (_) {
      final captured =
          verify(() => completeSchedule.call(captureAny())).captured.single
              as CompleteScheduleWithReflectionParams;
      expect(captured.scheduleId, 'sch-1');
      expect(captured.feelingEmoji, '🤲');
      expect(captured.plainReflectionText, 'Alhamdulillah tenang.');
    },
  );

  blocTest<TodayScheduleBloc, TodayScheduleState>(
    'complete gagal memancarkan error',
    build: () {
      when(() => completeSchedule.call(any()))
          .thenAnswer((_) async => const Left(ServerFailure(message: 'gagal')));
      return bloc;
    },
    act: (bloc) => bloc.add(CompleteTodayScheduleEvent(params, language: 'id')),
    expect: () => const [TodayScheduleLoading(), TodayScheduleError('gagal')],
  );
}

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/domain/repositories/weekly_recap_repository.dart';
import 'package:qurafy_app/features/weekly_recap/domain/usecases/get_weekly_recap_use_case.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/cubit/weekly_recap_cubit.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/cubit/weekly_recap_state.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/weekly_recap_dummy_data.dart';

class MockGetWeeklyRecapUseCase extends Mock implements GetWeeklyRecapUseCase {}

class MockWeeklyRecapRepository extends Mock implements WeeklyRecapRepository {}

WeeklyRecapModel _dummyRecap({bool isEmpty = false}) {
  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': isEmpty,
    'totalDurationMinutes': isEmpty ? 0 : 135,
    'totalPagesRead': isEmpty ? 0 : 30,
    'activeDays': 2,
    'targetMetDays': 2,
    'missedDays': 1,
    'pausedDays': 0,
    'dailyBreakdown': List.generate(
      7,
      (i) => {
        'date': '2026-09-${28 + i}',
        'dayName': ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][i],
        'status': i == 3 ? 'missed' : 'completed',
        'durationMinutes': 15,
        'pagesRead': 3,
        'isTargetMet': i != 3,
      },
    ),
  });
}

void main() {
  setUpAll(() {
    setWeeklyRecapUseDummyData(false);
    registerFallbackValue(const GetWeeklyRecapParams(weekStart: '2026-09-28'));
  });

  late MockGetWeeklyRecapUseCase getRecap;
  late MockWeeklyRecapRepository repository;

  setUp(() {
    getRecap = MockGetWeeklyRecapUseCase();
    repository = MockWeeklyRecapRepository();
  });

  WeeklyRecapCubit build() => WeeklyRecapCubit(getRecap, repository);

  test('initial state is WeeklyRecapInitial', () {
    expect(build().state, isA<WeeklyRecapInitial>());
  });

  blocTest<WeeklyRecapCubit, WeeklyRecapState>(
    'load → Loaded when isEmpty is false',
    build: build,
    setUp: () {
      when(() => getRecap(any())).thenAnswer((_) async => Right(_dummyRecap()));
    },
    act: (cubit) => cubit.load(weekStart: '2026-09-28'),
    expect: () => [isA<WeeklyRecapLoading>(), isA<WeeklyRecapLoaded>()],
  );

  blocTest<WeeklyRecapCubit, WeeklyRecapState>(
    'load → Empty when isEmpty is true',
    build: build,
    setUp: () {
      when(() => getRecap(any()))
          .thenAnswer((_) async => Right(_dummyRecap(isEmpty: true)));
    },
    act: (cubit) => cubit.load(weekStart: '2026-09-28'),
    expect: () => [isA<WeeklyRecapLoading>(), isA<WeeklyRecapEmpty>()],
  );

  blocTest<WeeklyRecapCubit, WeeklyRecapState>(
    'load → Error with WEEKLY_RECAP_PRO_REQUIRED code on 422',
    build: build,
    setUp: () {
      when(() => getRecap(any())).thenAnswer(
        (_) async => Left(
          ServerFailure(
            message: 'Pro required',
            code: 'WEEKLY_RECAP_PRO_REQUIRED',
            statusCode: 422,
          ),
        ),
      );
    },
    act: (cubit) => cubit.load(weekStart: '2026-09-28'),
    expect: () => [
      isA<WeeklyRecapLoading>(),
      predicate<WeeklyRecapError>((e) => e.code == 'WEEKLY_RECAP_PRO_REQUIRED'),
    ],
  );

  blocTest<WeeklyRecapCubit, WeeklyRecapState>(
    'dismiss persists via repository and emits Dismissed',
    build: build,
    setUp: () {
      when(() => repository.markDismissed(any())).thenAnswer((_) async {});
    },
    act: (cubit) => cubit.dismiss('2026-09-28'),
    expect: () => [const WeeklyRecapDismissed('2026-09-28')],
  );
}

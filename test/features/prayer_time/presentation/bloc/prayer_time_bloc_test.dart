import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/services/widget_data_service.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/domain/usecases/get_prayer_schedule_use_case.dart';
import 'package:qurafy_app/features/prayer_time/domain/usecases/get_prayer_week_schedule_use_case.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_state.dart';

class MockGetPrayerScheduleUseCase extends Mock
    implements GetPrayerScheduleUseCase {}

class MockGetPrayerWeekScheduleUseCase extends Mock
    implements GetPrayerWeekScheduleUseCase {}

class MockWidgetDataService extends Mock implements WidgetDataService {}

void main() {
  late MockGetPrayerScheduleUseCase mockUseCase;
  late MockGetPrayerWeekScheduleUseCase mockWeekUseCase;
  late MockWidgetDataService mockWidgetData;
  late PrayerTimeBloc bloc;

  final dummySchedule = PrayerSchedule(
    locationName: 'Jakarta, ID',
    subuh: DateTime(2026, 9, 11, 4, 35),
    terbit: DateTime(2026, 9, 11, 5, 50),
    dzuhur: DateTime(2026, 9, 11, 11, 55),
    ashar: DateTime(2026, 9, 11, 15, 10),
    maghrib: DateTime(2026, 9, 11, 17, 55),
    isya: DateTime(2026, 9, 11, 19, 5),
    nextPrayer: PrayerType.dzuhur,
    nextPrayerName: 'Dzuhur',
    nextPrayerTime: DateTime(2026, 9, 11, 11, 55),
    timeRemainingToNext: const Duration(hours: 1, minutes: 55),
  );

  setUp(() {
    mockUseCase = MockGetPrayerScheduleUseCase();
    mockWeekUseCase = MockGetPrayerWeekScheduleUseCase();
    mockWidgetData = MockWidgetDataService();

    when(() => mockWeekUseCase(const NoParams()))
        .thenAnswer((_) async => Right(<PrayerSchedule>[]));
    registerFallbackValue(<PrayerSchedule>[]);
    when(() => mockWidgetData.updatePrayerSchedule(any()))
        .thenAnswer((_) async {});

    bloc = PrayerTimeBloc(mockUseCase, mockWeekUseCase, mockWidgetData);
  });

  tearDown(() {
    bloc.close();
  });

  group('PrayerTimeBloc', () {
    test('initial state is PrayerTimeInitial', () {
      expect(bloc.state, const PrayerTimeInitial());
    });

    blocTest<PrayerTimeBloc, PrayerTimeState>(
      'emits [PrayerTimeLoading, PrayerTimeLoaded] on successful LoadPrayerTimeEvent',
      build: () {
        when(() => mockUseCase(const NoParams()))
            .thenAnswer((_) async => Right(dummySchedule));
        return bloc;
      },
      act: (bloc) => bloc.add(const LoadPrayerTimeEvent()),
      expect: () => [
        const PrayerTimeLoading(),
        isA<PrayerTimeLoaded>().having(
          (s) => s.schedule.locationName,
          'locationName',
          'Jakarta, ID',
        ),
      ],
    );

    blocTest<PrayerTimeBloc, PrayerTimeState>(
      'emits [PrayerTimeLoading, PrayerTimeError] on failure',
      build: () {
        when(() => mockUseCase(const NoParams())).thenAnswer(
          (_) async => const Left(ServerFailure(message: 'GPS Error')),
        );
        return bloc;
      },
      act: (bloc) => bloc.add(const LoadPrayerTimeEvent()),
      expect: () => [
        const PrayerTimeLoading(),
        const PrayerTimeError('GPS Error'),
      ],
    );

    blocTest<PrayerTimeBloc, PrayerTimeState>(
      'updates preview prayer on SelectPreviewPrayerEvent',
      build: () {
        when(() => mockUseCase(const NoParams()))
            .thenAnswer((_) async => Right(dummySchedule));
        return bloc;
      },
      seed: () => PrayerTimeLoaded(
        schedule: dummySchedule,
        lastUpdated: DateTime(2026, 9, 11, 10, 0),
      ),
      act: (bloc) => bloc.add(const SelectPreviewPrayerEvent(PrayerType.ashar)),
      expect: () => [
        isA<PrayerTimeLoaded>()
            .having((s) => s.previewPrayer, 'previewPrayer', PrayerType.ashar)
            .having((s) => s.previewInfo, 'previewInfo', contains('Ashar')),
      ],
    );

    blocTest<PrayerTimeBloc, PrayerTimeState>(
      'recalculates schedule on PrayerTimeTickEvent without reloading if next prayer not passed',
      build: () {
        return bloc;
      },
      seed: () => PrayerTimeLoaded(
        schedule: dummySchedule,
        lastUpdated: DateTime(2026, 9, 11, 10, 0),
      ),
      act: (bloc) => bloc.add(
        PrayerTimeTickEvent(currentTime: DateTime(2026, 9, 11, 10, 30)),
      ),
      expect: () => [
        isA<PrayerTimeLoaded>().having(
          (s) => s.schedule.timeRemainingToNext,
          'remaining',
          const Duration(hours: 1, minutes: 25),
        ),
      ],
    );
  });
}

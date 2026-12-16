import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/domain/usecases/get_prayer_schedule_use_case.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_state.dart';
import 'package:qurafy_app/features/settings/domain/repositories/user_profile_reader.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

class MockGetPrayerScheduleUseCase extends Mock
    implements GetPrayerScheduleUseCase {}

class _FakeUserProfileReader implements UserProfileReader {
  @override
  final String? gender;

  @override
  int get dailyTargetMinutes => 20;

  const _FakeUserProfileReader(this.gender);
}

PrayerSchedule _fridaySchedule() {
  final date = DateTime(2026, 9, 11);
  return PrayerSchedule(
    locationName: 'Jakarta, ID',
    subuh: DateTime(date.year, date.month, date.day, 4, 35),
    terbit: DateTime(date.year, date.month, date.day, 5, 50),
    dzuhur: DateTime(date.year, date.month, date.day, 11, 55),
    ashar: DateTime(date.year, date.month, date.day, 15, 10),
    maghrib: DateTime(date.year, date.month, date.day, 17, 55),
    isya: DateTime(date.year, date.month, date.day, 19, 5),
    nextPrayer: PrayerType.dzuhur,
    nextPrayerName: 'Dzuhur',
    nextPrayerTime: DateTime(date.year, date.month, date.day, 11, 55),
    timeRemainingToNext: const Duration(hours: 1, minutes: 55),
  );
}

void main() {
  late MockGetPrayerScheduleUseCase mockUseCase;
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

    bloc = PrayerTimeBloc(mockUseCase);
  });

  tearDown(() {
    bloc.close();
  });

  group('PrayerTimeBloc', () {
    test('initial state is PrayerTimeInitial', () {
      expect(bloc.state, const PrayerTimeInitial());
    });

    test('gender male pada hari Jumat menampilkan Jumuah', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('id'));
      final schedule = _fridaySchedule();
      final maleState = PrayerTimeLoaded(
        schedule: schedule,
        lastUpdated: schedule.dzuhur.subtract(const Duration(hours: 1)),
        gender: 'male',
      );
      final femaleState = PrayerTimeLoaded(
        schedule: schedule,
        lastUpdated: schedule.dzuhur.subtract(const Duration(hours: 1)),
        gender: 'female',
      );

      expect(maleState.localizedPreviewInfo(l10n), contains('Jumat'));
      expect(femaleState.localizedPreviewInfo(l10n), contains('Dzuhur'));
    });

    blocTest<PrayerTimeBloc, PrayerTimeState>(
      'meneruskan gender dari UserProfileReader ke state',
      build: () {
        when(() => mockUseCase(const NoParams()))
            .thenAnswer((_) async => Right(_fridaySchedule()));
        return PrayerTimeBloc(
          mockUseCase,
          const _FakeUserProfileReader('male'),
        );
      },
      act: (bloc) => bloc.add(const LoadPrayerTimeEvent()),
      expect: () => [
        const PrayerTimeLoading(),
        isA<PrayerTimeLoaded>().having((s) => s.gender, 'gender', 'male'),
      ],
    );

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

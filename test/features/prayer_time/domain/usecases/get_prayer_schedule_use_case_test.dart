import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/domain/repositories/prayer_time_repository.dart';
import 'package:qurafy_app/features/prayer_time/domain/usecases/get_prayer_schedule_use_case.dart';

class MockPrayerTimeRepository extends Mock implements PrayerTimeRepository {}

void main() {
  late MockPrayerTimeRepository mockRepository;
  late GetPrayerScheduleUseCase useCase;

  setUp(() {
    mockRepository = MockPrayerTimeRepository();
    useCase = GetPrayerScheduleUseCase(mockRepository);
  });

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
    timeRemainingToNext: const Duration(hours: 1, minutes: 30),
  );

  test(
    'calls repository getPrayerSchedule and returns right schedule',
    () async {
      when(() => mockRepository.getPrayerSchedule())
          .thenAnswer((_) async => dummySchedule);

      final result = await useCase(const NoParams());

      expect(result, Right(dummySchedule));
      verify(() => mockRepository.getPrayerSchedule()).called(1);
    },
  );
}

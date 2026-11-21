import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/storage/qurafy_in_memory_cache_manager.dart';
import 'package:qurafy_app/features/prayer_time/data/datasources/prayer_time_local_data_source.dart';
import 'package:qurafy_app/features/prayer_time/data/models/prayer_schedule_model.dart';
import 'package:qurafy_app/features/prayer_time/data/repositories/prayer_time_repository_impl.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/domain/services/prayer_widget_data_service.dart';

class MockPrayerTimeLocalDataSource extends Mock
    implements PrayerTimeLocalDataSource {}

class MockPrayerWidgetDataService extends Mock
    implements PrayerWidgetDataService {}

void main() {
  late MockPrayerTimeLocalDataSource localDataSource;
  late MockPrayerWidgetDataService widgetData;
  late QurafyInMemoryCacheManager cache;
  late PrayerTimeRepositoryImpl repository;

  PrayerScheduleModel scheduleFor(DateTime day) {
    return PrayerScheduleModel(
      locationName: 'Bandung, ID',
      subuh: DateTime(day.year, day.month, day.day, 4, 30),
      terbit: DateTime(day.year, day.month, day.day, 5, 45),
      dzuhur: DateTime(day.year, day.month, day.day, 11, 50),
      ashar: DateTime(day.year, day.month, day.day, 15, 10),
      maghrib: DateTime(day.year, day.month, day.day, 17, 55),
      isya: DateTime(day.year, day.month, day.day, 19, 5),
      nextPrayer: PrayerType.subuh,
      nextPrayerName: 'Subuh',
      nextPrayerTime: DateTime(day.year, day.month, day.day, 4, 30),
      timeRemainingToNext: Duration.zero,
    );
  }

  setUpAll(() {
    registerFallbackValue(<PrayerSchedule>[]);
  });

  setUp(() {
    localDataSource = MockPrayerTimeLocalDataSource();
    widgetData = MockPrayerWidgetDataService();
    cache = QurafyInMemoryCacheManager();
    repository = PrayerTimeRepositoryImpl(localDataSource, widgetData, cache);
    when(() => widgetData.updateWeek(any())).thenAnswer((_) async {});
  });

  test('cache kosong sebelum jadwal dihitung', () {
    expect(repository.cachedSchedule, isNull);
  });

  test('jadwal hari ini tersimpan di cache setelah dihitung', () async {
    final schedule = scheduleFor(DateTime.now());
    when(() => localDataSource.calculateWeekSchedule(days: 7))
        .thenAnswer((_) async => [schedule]);

    await repository.getPrayerSchedule();

    expect(repository.cachedSchedule, schedule);
  });

  test('jadwal dari hari lain tidak dipakai sebagai cache', () {
    cache.put(
      'prayer:schedule:2020-01-01',
      scheduleFor(DateTime(2020, 1, 1)),
      ttl: const Duration(hours: 24),
    );

    expect(repository.cachedSchedule, isNull);
  });

  test('pemanggil bersamaan menunggu satu perhitungan yang sama', () async {
    final schedule = scheduleFor(DateTime.now());
    when(() => localDataSource.calculateWeekSchedule(days: 7))
        .thenAnswer((_) async => [schedule]);

    await Future.wait([
      repository.getPrayerSchedule(),
      repository.getPrayerSchedule(),
    ]);

    verify(() => localDataSource.calculateWeekSchedule(days: 7)).called(1);
  });

  test(
    'panggilan berikutnya tetap menghitung ulang untuk posisi baru',
    () async {
      final schedule = scheduleFor(DateTime.now());
      when(() => localDataSource.calculateWeekSchedule(days: 7))
          .thenAnswer((_) async => [schedule]);

      await repository.getPrayerSchedule();
      await repository.getPrayerSchedule();

      verify(() => localDataSource.calculateWeekSchedule(days: 7)).called(2);
    },
  );
}

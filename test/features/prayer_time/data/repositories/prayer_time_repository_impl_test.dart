import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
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
    repository = PrayerTimeRepositoryImpl(localDataSource, widgetData);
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

  test('jadwal dari hari lain tidak dipakai sebagai cache', () async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    when(() => localDataSource.calculateWeekSchedule(days: 7))
        .thenAnswer((_) async => [scheduleFor(yesterday)]);

    await repository.getPrayerSchedule();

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
}

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/adhan_settings.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_alarm.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/domain/repositories/prayer_alarm_scheduler.dart';
import 'package:qurafy_app/features/prayer_time/domain/repositories/prayer_time_repository.dart';
import 'package:qurafy_app/features/haid/domain/repositories/haid_status_reader.dart';
import 'package:qurafy_app/features/prayer_time/domain/usecases/sync_prayer_alarms_use_case.dart';

class _FakeHaidStatus implements HaidStatusReader {
  @override
  bool get isActive => false;

  @override
  DateTime? get activeStart => null;
}

class _FakePrayerTimeRepository implements PrayerTimeRepository {
  @override
  PrayerSchedule? get cachedSchedule => null;

  @override
  Future<PrayerSchedule> getPrayerSchedule() async => _schedule;

  @override
  Future<List<PrayerSchedule>> getPrayerWeekSchedule({int days = 7}) async {
    return const [];
  }
}

class _RecordingScheduler implements PrayerAlarmScheduler {
  String? initializedLanguage;
  String? scheduledLanguage;

  @override
  Future<void> initialize({required String language}) async {
    initializedLanguage = language;
  }

  @override
  Future<void> refreshChannels({required String language}) async {}

  @override
  Future<void> schedule({
    required List<PrayerAlarm> alarms,
    required AdhanSettings settings,
    required String locationName,
    required String language,
    bool audibleInForeground = false,
  }) async {
    scheduledLanguage = language;
  }

  @override
  Future<bool> canExactAlarm() async => true;

  @override
  Future<bool> requestExactAlarmPermission() async => true;

  @override
  Future<void> cancelAll() async {}

  @override
  Future<String?> consumeLaunchPayload() async => null;
}

final _schedule = PrayerSchedule(
  locationName: 'Bandung, ID',
  subuh: DateTime(2026, 12, 5, 4, 30),
  terbit: DateTime(2026, 12, 5, 5, 45),
  dzuhur: DateTime(2026, 12, 5, 11, 50),
  ashar: DateTime(2026, 12, 5, 15, 10),
  maghrib: DateTime(2026, 12, 5, 17, 55),
  isya: DateTime(2026, 12, 5, 19, 5),
  nextPrayer: PrayerType.subuh,
  nextPrayerName: 'Subuh',
  nextPrayerTime: DateTime(2026, 12, 5, 4, 30),
  timeRemainingToNext: const Duration(hours: 1),
);

void main() {
  group('SyncPrayerAlarmsUseCase', () {
    test('meneruskan bahasa ke initialize dan schedule', () async {
      final scheduler = _RecordingScheduler();
      final useCase = SyncPrayerAlarmsUseCase(
        _FakePrayerTimeRepository(),
        scheduler,
        _FakeHaidStatus(),
      );

      await useCase(
        const SyncPrayerAlarmsParams(
          settings: AdhanSettings(enabled: true),
          language: 'en',
        ),
      );

      expect(scheduler.initializedLanguage, 'en');
      expect(scheduler.scheduledLanguage, 'en');
    });

    test('tidak menjadwalkan apa pun saat sakelar induk mati', () async {
      final scheduler = _RecordingScheduler();
      final useCase = SyncPrayerAlarmsUseCase(
        _FakePrayerTimeRepository(),
        scheduler,
        _FakeHaidStatus(),
      );

      await useCase(
        const SyncPrayerAlarmsParams(settings: AdhanSettings(), language: 'id'),
      );

      expect(scheduler.initializedLanguage, 'id');
      expect(scheduler.scheduledLanguage, isNull);
    });
  });
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/adhan_settings.dart';
import '../repositories/prayer_alarm_scheduler.dart';
import '../repositories/prayer_time_repository.dart';
import '../services/prayer_alarm_planner.dart';

/// Menyelaraskan alarm waktu sholat dengan preferensi pengguna dan jadwal
/// terbaru. Selalu membatalkan alarm lama lebih dulu supaya hasilnya idempoten
/// walau dipanggil berkali-kali.
@injectable
class SyncPrayerAlarmsUseCase extends UseCase<void, AdhanSettings> {
  final PrayerTimeRepository _prayerRepository;
  final PrayerAlarmScheduler _scheduler;

  const SyncPrayerAlarmsUseCase(this._prayerRepository, this._scheduler);

  @override
  Future<void> processCall(AdhanSettings params) async {
    await _scheduler.initialize();
    await _scheduler.cancelAll();

    if (!params.enabled) return;

    final days = await _prayerRepository.getPrayerWeekSchedule(
      days: PrayerAlarmPlanner.maxDays,
    );
    final alarms = PrayerAlarmPlanner.plan(
      days: days,
      settings: params,
      now: DateTime.now(),
    );

    await _scheduler.schedule(
      alarms: alarms,
      settings: params,
      locationName: days.isEmpty ? 'Indonesia' : days.first.locationName,
    );
  }
}

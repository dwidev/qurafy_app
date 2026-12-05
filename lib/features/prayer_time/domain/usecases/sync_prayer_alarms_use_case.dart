import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/adhan_settings.dart';
import '../repositories/prayer_alarm_scheduler.dart';
import '../repositories/prayer_time_repository.dart';
import '../services/prayer_alarm_planner.dart';

class SyncPrayerAlarmsParams extends Equatable {
  final AdhanSettings settings;

  /// Kode bahasa aktif (`id`/`en`), diberikan pemanggil (bloc).
  final String language;

  const SyncPrayerAlarmsParams({
    required this.settings,
    required this.language,
  });

  @override
  List<Object?> get props => [settings, language];
}

/// Menyelaraskan alarm waktu sholat dengan preferensi pengguna dan jadwal
/// terbaru. Selalu membatalkan alarm lama lebih dulu supaya hasilnya idempoten
/// walau dipanggil berkali-kali.
@injectable
class SyncPrayerAlarmsUseCase extends UseCase<void, SyncPrayerAlarmsParams> {
  final PrayerTimeRepository _prayerRepository;
  final PrayerAlarmScheduler _scheduler;

  const SyncPrayerAlarmsUseCase(this._prayerRepository, this._scheduler);

  @override
  Future<void> processCall(SyncPrayerAlarmsParams params) async {
    await _scheduler.initialize(language: params.language);
    await _scheduler.cancelAll();

    if (!params.settings.enabled) return;

    final days = await _prayerRepository.getPrayerWeekSchedule(
      days: PrayerAlarmPlanner.maxDays,
    );
    final alarms = PrayerAlarmPlanner.plan(
      days: days,
      settings: params.settings,
      now: DateTime.now(),
    );

    await _scheduler.schedule(
      alarms: alarms,
      settings: params.settings,
      locationName: days.isEmpty ? 'Indonesia' : days.first.locationName,
      language: params.language,
    );
  }
}

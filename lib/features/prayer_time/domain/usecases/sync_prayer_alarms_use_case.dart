import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../haid/domain/repositories/haid_status_reader.dart';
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
  final HaidStatusReader _haidStatus;

  const SyncPrayerAlarmsUseCase(
    this._prayerRepository,
    this._scheduler,
    this._haidStatus,
  );

  @override
  Future<void> processCall(SyncPrayerAlarmsParams params) async {
    await _scheduler.initialize(language: params.language);
    await _scheduler.cancelAll();

    if (!params.settings.enabled) return;

    final days = await _prayerRepository.getPrayerWeekSchedule(
      days: PrayerAlarmPlanner.maxDays,
    );
    final now = DateTime.now();
    final haidStart = _haidStatus.isActive ? _haidStatus.activeStart : null;
    final alarms = PrayerAlarmPlanner.plan(
      days: days,
      settings: params.settings,
      now: now,
      isExcluded: haidStart == null
          ? null
          : (date) {
              final day = DateTime(date.year, date.month, date.day);
              final today = DateTime(now.year, now.month, now.day);
              final start = DateTime(
                haidStart.year,
                haidStart.month,
                haidStart.day,
              );
              return !day.isBefore(start) && !day.isAfter(today);
            },
    );

    await _scheduler.schedule(
      alarms: alarms,
      settings: params.settings,
      locationName: days.isEmpty ? 'Indonesia' : days.first.locationName,
      language: params.language,
    );
  }
}

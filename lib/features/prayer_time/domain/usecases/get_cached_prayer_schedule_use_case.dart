import 'package:injectable/injectable.dart';

import '../entities/prayer_schedule.dart';
import '../repositories/prayer_time_repository.dart';

/// Jadwal sholat hari ini dari cache memori, tanpa memicu perhitungan baru.
/// `null` berarti belum pernah dihitung pada hari ini.
@injectable
class GetCachedPrayerScheduleUseCase {
  final PrayerTimeRepository _repository;

  const GetCachedPrayerScheduleUseCase(this._repository);

  PrayerSchedule? call() => _repository.cachedSchedule;
}

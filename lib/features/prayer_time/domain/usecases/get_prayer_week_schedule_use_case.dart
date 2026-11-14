import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/prayer_schedule.dart';
import '../repositories/prayer_time_repository.dart';

/// Jadwal beberapa hari sekaligus, dipakai penjadwalan alarm dan timer
/// adzan di dalam aplikasi.
@injectable
class GetPrayerWeekScheduleUseCase extends UseCase<List<PrayerSchedule>, int> {
  final PrayerTimeRepository _repository;

  const GetPrayerWeekScheduleUseCase(this._repository);

  @override
  Future<List<PrayerSchedule>> processCall(int days) {
    return _repository.getPrayerWeekSchedule(days: days);
  }
}

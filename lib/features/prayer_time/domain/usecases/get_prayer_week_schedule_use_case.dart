import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/prayer_schedule.dart';
import '../repositories/prayer_time_repository.dart';

@injectable
class GetPrayerWeekScheduleUseCase
    extends UseCase<List<PrayerSchedule>, NoParams> {
  final PrayerTimeRepository _repository;

  const GetPrayerWeekScheduleUseCase(this._repository);

  @override
  Future<List<PrayerSchedule>> processCall(NoParams params) {
    return _repository.getPrayerWeekSchedule();
  }
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/prayer_schedule.dart';
import '../repositories/prayer_time_repository.dart';

@injectable
class GetPrayerScheduleUseCase extends UseCase<PrayerSchedule, NoParams> {
  final PrayerTimeRepository _repository;

  const GetPrayerScheduleUseCase(this._repository);

  @override
  Future<PrayerSchedule> processCall(NoParams params) {
    return _repository.getPrayerSchedule();
  }
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/prayer_schedule.dart';
import '../repositories/prayer_time_repository.dart';
import '../services/prayer_widget_data_service.dart';

@injectable
class GetPrayerScheduleUseCase extends UseCase<PrayerSchedule, NoParams> {
  final PrayerTimeRepository _repository;
  final PrayerWidgetDataService _widgetData;

  const GetPrayerScheduleUseCase(this._repository, this._widgetData);

  @override
  Future<PrayerSchedule> processCall(NoParams params) async {
    final week = await _repository.getPrayerWeekSchedule();
    await _widgetData.updateWeek(week);
    return week.first;
  }
}

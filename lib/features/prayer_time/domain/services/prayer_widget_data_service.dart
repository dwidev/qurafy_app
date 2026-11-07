import 'package:injectable/injectable.dart';

import '../../../../core/services/widget_data_service.dart';
import '../entities/prayer_schedule.dart';

/// Snapshot jadwal tujuh hari untuk widget sholat.
@lazySingleton
class PrayerWidgetDataService extends WidgetDataService {
  Future<void> updateWeek(List<PrayerSchedule> week) async {
    if (week.isEmpty) return;

    await writeSnapshot('updatePrayerSchedule', {
      'city': week.first.locationName,
      'days': [
        for (final day in week)
          {
            'date': date(day.subuh),
            'subuh': hourMinute(day.subuh),
            'terbit': hourMinute(day.terbit),
            'dzuhur': hourMinute(day.dzuhur),
            'ashar': hourMinute(day.ashar),
            'maghrib': hourMinute(day.maghrib),
            'isya': hourMinute(day.isya),
          },
      ],
    });
  }
}

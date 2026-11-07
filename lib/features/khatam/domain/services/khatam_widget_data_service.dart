import 'package:injectable/injectable.dart';

import '../../../../core/services/widget_data_service.dart';
import '../entities/khatam_overview.dart';

/// Snapshot rencana khatam untuk widget.
///
/// Saat hari ini sudah selesai, widget menampilkan satu jadwal besok; selama
/// belum, target hari ini yang jadi fokus dan tidak ada jadwal berikutnya.
@lazySingleton
class KhatamWidgetDataService extends WidgetDataService {
  Future<void> sync(KhatamOverview? overview) async {
    final plan = overview?.plan;
    if (overview == null || plan == null) {
      await clearSnapshot('clearKhatamPlan');
      return;
    }

    final today = overview.todaySchedule;
    final nextSchedules = <Map<String, Object>>[];
    if (today != null && today.isCompleted) {
      for (final item in overview.schedules) {
        if (item.dayNumber <= today.dayNumber) continue;
        nextSchedules.add({
          'day': item.dayNumber,
          'startSurah': item.startPosition.surahNameId,
          'startSurahArabic': item.startPosition.surahNameArabic,
          'startVerse': item.startPosition.verse,
          'endSurah': item.endPosition.surahNameId,
          'endSurahArabic': item.endPosition.surahNameArabic,
          'endVerse': item.endPosition.verse,
        });
        break;
      }
    }

    await writeSnapshot('updateKhatamPlan', {
      'name': plan.name,
      'day': overview.currentDay,
      'totalDays': overview.totalDays,
      'percent': overview.progressPercentage.round(),
      'daysRemaining': overview.remainingDays,
      'streak': overview.streakDays,
      'todayStartSurah': today?.startPosition.surahNameId ?? '',
      'todayStartSurahArabic': today?.startPosition.surahNameArabic ?? '',
      'todayStartVerse': today?.startPosition.verse ?? 0,
      'todayEndSurah': today?.endPosition.surahNameId ?? '',
      'todayEndSurahArabic': today?.endPosition.surahNameArabic ?? '',
      'todayEndVerse': today?.endPosition.verse ?? 0,
      'todayCompleted': today?.isCompleted ?? false,
      'isPaused': plan.isPaused,
      'nextSchedules': nextSchedules,
    });
  }

  /// Logout: rencana pengguna sebelumnya tidak relevan lagi untuk akun
  /// berikutnya di perangkat ini.
  Future<void> clear() => clearSnapshot('clearKhatamPlan');
}

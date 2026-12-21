import '../domain/entities/ramadan_daily_quote.dart';
import '../domain/entities/ramadan_day_record.dart';
import '../domain/entities/ramadan_plan_config.dart';
import '../domain/entities/ramadan_progress_profile.dart';
import '../domain/entities/ramadan_reminders.dart';

/// Kumpulan data dummy lokal untuk pratinjau UI Mode Ramadan 1448 H.
///
/// TODO(ramadan-api): Ganti sumber data dummy ini dengan endpoint backend Mode
/// Ramadan (rencana, check-in harian, streak, pengingat, dan status lencana)
/// saat kontrak API tersedia.
class RamadanMockData {
  RamadanMockData._();

  static const int hijriYear = 1448;
  static const int currentDay = 12;
  static const int totalDays = 30;
  static const int initialCompletedJuz = 8;
  static const int initialCompletedPages = 240;
  static const int initialStreakDays = 7;

  /// Daftar pilihan preset rencana khatam Ramadan untuk layar pemilihan target.
  static const List<RamadanPlanConfig> planPresets = [
    RamadanPlanConfig(
      type: RamadanPlanTargetType.juz30,
      targetJuz: 30,
      pagesPerDay: 20,
      totalDays: totalDays,
    ),
    RamadanPlanConfig(
      type: RamadanPlanTargetType.juz15,
      targetJuz: 15,
      pagesPerDay: 10,
      totalDays: totalDays,
    ),
    RamadanPlanConfig(
      type: RamadanPlanTargetType.pages20,
      targetJuz: 30,
      pagesPerDay: 20,
      totalDays: totalDays,
    ),
    RamadanPlanConfig(
      type: RamadanPlanTargetType.custom,
      targetJuz: 18,
      pagesPerDay: 12,
      totalDays: totalDays,
    ),
  ];

  /// Doa & ayat harian contoh untuk menemani pengguna di Hub Ramadan.
  static const RamadanDailyQuote defaultDailyQuote = RamadanDailyQuote(
    day: currentDay,
    arabicText:
        'رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ',
    translationId: 'Ya Tuhan kami, terimalah amal dari kami. Sungguh, Engkaulah Yang Maha Mendengar lagi Maha Mengetahui.',
    translationEn: 'Our Lord, accept this from us. Indeed, You are the All-Hearing, the All-Knowing.',
    reference: 'QS. Al-Baqarah: 127',
  );

  /// Membangun profil progres awal Mode Ramadan 1448 H (hari ke-12, target
  /// 30 juz, 8 juz / 240 halaman terbaca, streak 7 hari).
  static RamadanProgressProfile initialProfile() {
    const plan = RamadanPlanConfig(
      type: RamadanPlanTargetType.juz30,
      targetJuz: 30,
      pagesPerDay: 20,
      totalDays: totalDays,
      isActive: true,
      startedAtDay: 1,
    );

    final days = List<RamadanDayRecord>.generate(totalDays, (index) {
      final day = index + 1;
      if (day < currentDay) {
        final missed = day == 4;
        return RamadanDayRecord(
          day: day,
          tilawahDone: !missed,
          puasaDone: true,
          tarawihDone: day != 4 && day != 8,
          pagesRead: missed ? 6 : 20,
          targetPages: plan.pagesPerDay,
        );
      }
      if (day == currentDay) {
        return RamadanDayRecord(
          day: day,
          tilawahDone: false,
          puasaDone: true,
          tarawihDone: false,
          pagesRead: 10,
          targetPages: plan.pagesPerDay,
        );
      }
      return RamadanDayRecord(
        day: day,
        tilawahDone: false,
        puasaDone: false,
        tarawihDone: false,
        pagesRead: 0,
        targetPages: plan.pagesPerDay,
      );
    });

    return RamadanProgressProfile(
      hijriYear: hijriYear,
      currentDay: currentDay,
      totalDays: totalDays,
      completedJuz: initialCompletedJuz,
      completedPages: initialCompletedPages,
      streakDays: initialStreakDays,
      plan: plan,
      days: days,
      reminders: const RamadanReminders(
        tilawahEnabled: true,
        imsakIftarEnabled: true,
        tarawihEnabled: false,
      ),
      dailyQuote: defaultDailyQuote,
      presenceTrophyAchieved: true,
      khatamTrophyAchieved: false,
    );
  }
}

import 'package:equatable/equatable.dart';

import 'ramadan_daily_quote.dart';
import 'ramadan_day_record.dart';
import 'ramadan_plan_config.dart';
import 'ramadan_reminders.dart';

/// Profil progres Mode Ramadan 1448 H yang merangkum rencana, jejak 30 hari,
/// streak, pengingat, serta status koleksi lencana Ramadan.
class RamadanProgressProfile extends Equatable {
  final int hijriYear;
  final int currentDay;
  final int totalDays;
  final int completedJuz;
  final int completedPages;
  final int streakDays;
  final RamadanPlanConfig plan;
  final List<RamadanDayRecord> days;
  final RamadanReminders reminders;
  final RamadanDailyQuote dailyQuote;
  final bool presenceTrophyAchieved;
  final bool khatamTrophyAchieved;

  const RamadanProgressProfile({
    required this.hijriYear,
    required this.currentDay,
    required this.totalDays,
    required this.completedJuz,
    required this.completedPages,
    required this.streakDays,
    required this.plan,
    required this.days,
    required this.reminders,
    required this.dailyQuote,
    required this.presenceTrophyAchieved,
    required this.khatamTrophyAchieved,
  });

  /// Jumlah sisa hari menuju akhir bulan Ramadan.
  int get remainingDays => (totalDays - currentDay).clamp(0, totalDays);

  /// Rasio progres juz terhadap target rencana aktif (0.0–1.0).
  double get progressRatio {
    final target = plan.targetJuz <= 0 ? 30 : plan.targetJuz;
    return (completedJuz / target).clamp(0.0, 1.0);
  }

  /// Catatan aktivitas untuk hari Ramadan berjalan.
  RamadanDayRecord get todayRecord => dayRecord(currentDay);

  /// Jumlah hari yang tilawahnya tuntas hingga hari berjalan.
  int get completedDaysCount => days
      .where((record) => record.day <= currentDay && record.isCompleted)
      .length;

  /// Mengambil catatan untuk hari tertentu (1..30).
  RamadanDayRecord dayRecord(int day) {
    final clamped = day.clamp(1, days.length);
    return days[clamped - 1];
  }

  /// Membuat salinan profil progres dengan perubahan tertentu.
  RamadanProgressProfile copyWith({
    int? hijriYear,
    int? currentDay,
    int? totalDays,
    int? completedJuz,
    int? completedPages,
    int? streakDays,
    RamadanPlanConfig? plan,
    List<RamadanDayRecord>? days,
    RamadanReminders? reminders,
    RamadanDailyQuote? dailyQuote,
    bool? presenceTrophyAchieved,
    bool? khatamTrophyAchieved,
  }) {
    return RamadanProgressProfile(
      hijriYear: hijriYear ?? this.hijriYear,
      currentDay: currentDay ?? this.currentDay,
      totalDays: totalDays ?? this.totalDays,
      completedJuz: completedJuz ?? this.completedJuz,
      completedPages: completedPages ?? this.completedPages,
      streakDays: streakDays ?? this.streakDays,
      plan: plan ?? this.plan,
      days: days ?? this.days,
      reminders: reminders ?? this.reminders,
      dailyQuote: dailyQuote ?? this.dailyQuote,
      presenceTrophyAchieved:
          presenceTrophyAchieved ?? this.presenceTrophyAchieved,
      khatamTrophyAchieved: khatamTrophyAchieved ?? this.khatamTrophyAchieved,
    );
  }

  @override
  List<Object?> get props => [
    hijriYear,
    currentDay,
    totalDays,
    completedJuz,
    completedPages,
    streakDays,
    plan,
    days,
    reminders,
    dailyQuote,
    presenceTrophyAchieved,
    khatamTrophyAchieved,
  ];
}

import 'package:equatable/equatable.dart';

/// Satu batang aktivitas menit per hari pada pekan berjalan (§3.20.14
/// `WeeklyBar`).
class KhatamWeeklyBar extends Equatable {
  /// Label hari singkat, mis. `"Sen"`.
  final String day;

  final DateTime date;

  /// Menit baca kolektif pada hari itu.
  final int durationMinutes;

  final bool isToday;

  const KhatamWeeklyBar({
    required this.day,
    required this.date,
    required this.durationMinutes,
    required this.isToday,
  });

  @override
  List<Object?> get props => [day, date, durationMinutes, isToday];
}

/// Aktivitas menit per hari pada pekan berjalan (Senin–Minggu) di zona host
/// (§3.20.14 `WeeklyActivityGroup`).
class KhatamWeeklyActivityGroup extends Equatable {
  /// Label rentang pekan, mis. `"7 – 13 Sep"`.
  final String weekRange;

  /// Total menit baca kolektif pada pekan itu.
  final int totalDurationMinutes;

  /// Tujuh batang (Senin–Minggu), `durationMinutes` per hari.
  final List<KhatamWeeklyBar> bars;

  const KhatamWeeklyActivityGroup({
    required this.weekRange,
    required this.totalDurationMinutes,
    required this.bars,
  });

  /// `true` bila server tak mengirim satu pun batang (belum ada data).
  bool get isEmpty => bars.isEmpty;

  @override
  List<Object?> get props => [weekRange, totalDurationMinutes, bars];
}

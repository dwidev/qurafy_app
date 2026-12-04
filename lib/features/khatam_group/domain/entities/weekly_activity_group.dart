import 'package:equatable/equatable.dart';

import '../../../analytics/domain/entities/analytics_duration.dart';

/// Satu batang aktivitas per hari pada pekan yang sedang ditampilkan
/// (§3.20.14 `WeeklyBar`; bawaan pekan lalu).
class KhatamWeeklyBar extends Equatable {
  /// Label hari singkat, mis. `"Sen"`.
  final String day;

  final DateTime date;

  /// Durasi baca kolektif pada hari itu (objek `Duration` dari server).
  final AnalyticsDuration duration;

  final bool isToday;

  const KhatamWeeklyBar({
    required this.day,
    required this.date,
    required this.duration,
    required this.isToday,
  });

  @override
  List<Object?> get props => [day, date, duration, isToday];
}

/// Aktivitas per hari satu pekan (Senin–Minggu) di zona host
/// (§3.20.14 `WeeklyActivityGroup`). Bawaan pekan lalu; pekan lain diminta
/// lewat query `weekStart`, di-clamp server ke rentang grup.
class KhatamWeeklyActivityGroup extends Equatable {
  /// Label rentang pekan, mis. `"7 – 13 Sep"`.
  final String weekRange;

  /// Total durasi baca kolektif pada pekan itu (objek `Duration` dari server).
  final AnalyticsDuration totalDuration;

  /// Tujuh batang (Senin–Minggu), `duration` per hari.
  final List<KhatamWeeklyBar> bars;

  const KhatamWeeklyActivityGroup({
    required this.weekRange,
    required this.totalDuration,
    required this.bars,
  });

  /// `true` bila server tak mengirim satu pun batang (belum ada data).
  bool get isEmpty => bars.isEmpty;

  @override
  List<Object?> get props => [weekRange, totalDuration, bars];
}

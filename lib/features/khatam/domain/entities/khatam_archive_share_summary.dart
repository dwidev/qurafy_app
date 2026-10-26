import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
import 'khatam_archive.dart';

class KhatamArchiveShareSummary extends Equatable {
  const KhatamArchiveShareSummary({
    required this.startDate,
    required this.completedAt,
    required this.totalDays,
    required this.totalReading,
    required this.pagesRead,
    required this.startingSurah,
  });

  final DateTime startDate;
  final DateTime completedAt;
  final int totalDays;

  /// Total durasi baca plan (`totalReading` di contract §3.18).
  final ReadingDuration totalReading;

  final int pagesRead;
  final KhatamStartingSurah startingSurah;

  @override
  List<Object?> get props => [
    startDate,
    completedAt,
    totalDays,
    totalReading,
    pagesRead,
    startingSurah,
  ];
}

import 'package:equatable/equatable.dart';

import 'khatam_archive.dart';

class KhatamArchiveShareSummary extends Equatable {
  const KhatamArchiveShareSummary({
    required this.startDate,
    required this.completedAt,
    required this.totalDays,
    required this.totalReadingSeconds,
    required this.pagesRead,
    required this.startingSurah,
  });

  final DateTime startDate;
  final DateTime completedAt;
  final int totalDays;
  final int totalReadingSeconds;
  final int pagesRead;
  final KhatamStartingSurah startingSurah;

  @override
  List<Object?> get props => [
    startDate,
    completedAt,
    totalDays,
    totalReadingSeconds,
    pagesRead,
    startingSurah,
  ];
}

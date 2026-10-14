import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/position.dart';

class KhatamStartingSurah extends Equatable {
  const KhatamStartingSurah({required this.number, required this.name});

  final int number;
  final String name;

  @override
  List<Object?> get props => [number, name];
}

class KhatamArchive extends Equatable {
  const KhatamArchive({
    required this.planId,
    required this.title,
    required this.startPosition,
    required this.startSource,
    required this.startDate,
    required this.completedAt,
    required this.totalDays,
    required this.totalReadingSeconds,
    required this.pagesRead,
    required this.startingSurah,
    required this.adjustmentCount,
  });

  final String planId;
  final String title;
  final Position startPosition;
  final String startSource;
  final DateTime startDate;
  final DateTime completedAt;
  final int totalDays;
  final int totalReadingSeconds;
  final int pagesRead;
  final KhatamStartingSurah startingSurah;
  final int? adjustmentCount;

  @override
  List<Object?> get props => [
    planId,
    title,
    startPosition,
    startSource,
    startDate,
    completedAt,
    totalDays,
    totalReadingSeconds,
    pagesRead,
    startingSurah,
    adjustmentCount,
  ];
}

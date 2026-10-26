import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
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
    required this.totalReading,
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

  /// Total durasi baca plan ini (`totalReading` di contract).
  ///
  /// Seluruh satuan dihitung server; klien hanya menampilkan.
  final ReadingDuration totalReading;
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
    totalReading,
    pagesRead,
    startingSurah,
    adjustmentCount,
  ];
}

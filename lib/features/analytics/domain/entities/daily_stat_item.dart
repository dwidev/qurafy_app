import 'package:equatable/equatable.dart';

class DailyStatItem extends Equatable {
  final DateTime date;
  final int durationSeconds;
  final int pagesRead;
  final int versesRead;
  final int sessionCount;
  final bool isTargetMet;

  const DailyStatItem({
    required this.date,
    required this.durationSeconds,
    required this.pagesRead,
    required this.versesRead,
    required this.sessionCount,
    required this.isTargetMet,
  });

  @override
  List<Object?> get props => [
    date,
    durationSeconds,
    pagesRead,
    versesRead,
    sessionCount,
    isTargetMet,
  ];
}

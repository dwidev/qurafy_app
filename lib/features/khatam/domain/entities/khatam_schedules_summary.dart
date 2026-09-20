import 'package:equatable/equatable.dart';

class KhatamSchedulesSummary extends Equatable {
  final int total;
  final int upcoming;
  final int completed;

  const KhatamSchedulesSummary({
    required this.total,
    required this.upcoming,
    required this.completed,
  });

  const KhatamSchedulesSummary.zero() : total = 0, upcoming = 0, completed = 0;

  @override
  List<Object?> get props => [total, upcoming, completed];
}

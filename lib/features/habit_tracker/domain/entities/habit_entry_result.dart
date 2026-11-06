import 'package:equatable/equatable.dart';

/// Hasil `PUT /api/v1/habits/:id/entries/:date` (`docs/api-contract.md` §12.4).
class HabitEntryResult extends Equatable {
  final String id;
  final String date;
  final int value;
  final bool done;
  final int streak;

  const HabitEntryResult({
    required this.id,
    required this.date,
    required this.value,
    required this.done,
    required this.streak,
  });

  @override
  List<Object?> get props => [id, date, value, done, streak];
}

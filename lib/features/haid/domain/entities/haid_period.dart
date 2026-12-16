import 'package:equatable/equatable.dart';

/// Satu siklus haid yang dicatat server.
///
/// [endedOn] `null` berarti siklus masih berjalan.
class HaidPeriod extends Equatable {
  final String id;
  final DateTime startedOn;
  final DateTime? endedOn;
  final String? note;

  /// Perkiraan selesai H dari server = startedOn + period_length_days - 1.
  final DateTime? expectedEndOn;

  const HaidPeriod({
    required this.id,
    required this.startedOn,
    this.endedOn,
    this.note,
    this.expectedEndOn,
  });

  bool get isActive => endedOn == null;

  /// Lama siklus dalam hari, termasuk hari pertama dan terakhir.
  int get days {
    final end = endedOn;
    if (end == null) return 0;
    final startDate = DateTime(startedOn.year, startedOn.month, startedOn.day);
    final endDate = DateTime(end.year, end.month, end.day);
    return endDate.difference(startDate).inDays + 1;
  }

  @override
  List<Object?> get props => [id, startedOn, endedOn, note, expectedEndOn];
}

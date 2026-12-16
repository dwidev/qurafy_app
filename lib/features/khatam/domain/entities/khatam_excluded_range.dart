import 'package:equatable/equatable.dart';

/// Rentang hari yang dikecualikan dari rencana khatam (mis. haid). Server
/// mencerminkan siklus haid aktif ke rentang ini supaya jadwal tidak
/// dihitung sebagai terlewat.
class KhatamExcludedRange extends Equatable {
  final String id;
  final DateTime startDate;
  final DateTime endDate;

  const KhatamExcludedRange({
    required this.id,
    required this.startDate,
    required this.endDate,
  });

  bool covers(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  @override
  List<Object?> get props => [id, startDate, endDate];
}

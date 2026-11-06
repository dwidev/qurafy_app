import 'package:equatable/equatable.dart';

/// Hasil `PUT /api/v1/habits/prayers/:prayerKey/entries/:date`
/// (`docs/api-contract.md` §12.7).
class PrayerEntryResult extends Equatable {
  final String date;
  final String prayerKey;
  final bool done;
  final int doneCount;
  final int total;

  const PrayerEntryResult({
    required this.date,
    required this.prayerKey,
    required this.done,
    required this.doneCount,
    required this.total,
  });

  @override
  List<Object?> get props => [date, prayerKey, done, doneCount, total];
}

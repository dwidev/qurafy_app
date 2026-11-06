import '../../domain/entities/prayer_entry_result.dart';

class PrayerEntryResultModel extends PrayerEntryResult {
  const PrayerEntryResultModel({
    required super.date,
    required super.prayerKey,
    required super.done,
    required super.doneCount,
    required super.total,
  });

  factory PrayerEntryResultModel.fromJson(Map<String, dynamic> json) {
    return PrayerEntryResultModel(
      date: json['date'] as String? ?? '',
      prayerKey: json['prayerKey'] as String? ?? '',
      done: json['done'] as bool? ?? false,
      doneCount: (json['doneCount'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 5,
    );
  }
}

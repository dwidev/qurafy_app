import '../../domain/entities/khatam_group_analytics.dart';
import 'verse_position_model.dart';

/// DTO `MemberReading` (`docs/api-contract.md` §3.20.0, §3.20.14).
class MemberReadingModel extends KhatamReadingDetail {
  const MemberReadingModel({
    required super.id,
    required super.verseRange,
    required super.status,
    required super.date,
    super.start,
    super.end,
    super.verseCount,
    super.timeRange,
  });

  factory MemberReadingModel.fromJson(Map<String, dynamic> json) {
    return MemberReadingModel(
      id: json['id'] as String? ?? '',
      verseRange: json['verseRange'] as String? ?? '',
      status: KhatamReadingStatus.fromWire(json['status'] as String?),
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      start: VersePositionModel.tryFromJson(json['start']),
      end: VersePositionModel.tryFromJson(json['end']),
      verseCount: json['verseCount'] as int?,
      timeRange: json['timeRange'] as String? ?? '',
    );
  }
}

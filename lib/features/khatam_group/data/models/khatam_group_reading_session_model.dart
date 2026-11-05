import '../../../../core/data/reading_duration_parser.dart';
import '../../domain/entities/khatam_group_reading_session.dart';
import 'verse_position_model.dart';

/// DTO `KhatamGroupReadingSession` (`docs/api-contract.md` §3.20.20).
class KhatamGroupReadingSessionModel extends KhatamGroupReadingSession {
  const KhatamGroupReadingSessionModel({
    required super.id,
    required super.groupId,
    required super.slotId,
    required super.start,
    super.end,
    required super.startedAt,
    super.endedAt,
    required super.duration,
    super.createdAt,
  });

  factory KhatamGroupReadingSessionModel.fromJson(Map<String, dynamic> json) {
    return KhatamGroupReadingSessionModel(
      id: json['id'] as String? ?? '',
      groupId: json['groupId'] as String? ?? '',
      slotId: json['slotId'] as String? ?? '',
      start:
          VersePositionModel.tryFromJson(json['start']) ??
          const VersePositionModel(
            page: 0,
            surah: 0,
            verse: 0,
            juz: 0,
            surahNameId: '',
            surahNameArabic: '',
          ),
      end: VersePositionModel.tryFromJson(json['end']),
      startedAt:
          DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.now(),
      endedAt: _tryParseDate(json['endedAt']),
      duration: readingDurationFromJson(json['duration']),
      createdAt: _tryParseDate(json['createdAt']),
    );
  }

  static DateTime? _tryParseDate(Object? raw) {
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}

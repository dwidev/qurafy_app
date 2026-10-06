import '../../domain/entities/verse_position.dart';

/// DTO `VersePosition` (`docs/api-contract.md` §3.20.0).
///
/// Strict camelCase, tanpa fallback key (`migration-api-contract-roadmap.md` §1).
class VersePositionModel extends VersePosition {
  const VersePositionModel({
    required super.surah,
    required super.verse,
    required super.surahNameId,
    required super.surahNameArabic,
    super.juz,
    super.page,
  });

  factory VersePositionModel.fromJson(Map<String, dynamic> json) {
    return VersePositionModel(
      surah: json['surah'] as int? ?? 0,
      verse: json['verse'] as int? ?? 0,
      surahNameId: json['surahNameId'] as String? ?? '',
      surahNameArabic: json['surahNameArabic'] as String? ?? '',
      juz: json['juz'] as int?,
      page: json['page'] as int?,
    );
  }

  /// `null`-safe parser: `start`/`end` boleh `null` di wire.
  static VersePositionModel? tryFromJson(Object? raw) {
    if (raw is Map<String, dynamic>) {
      return VersePositionModel.fromJson(raw);
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'surah': surah,
      'verse': verse,
      'surahNameId': surahNameId,
      'surahNameArabic': surahNameArabic,
      if (juz != null) 'juz': juz,
      if (page != null) 'page': page,
    };
  }
}

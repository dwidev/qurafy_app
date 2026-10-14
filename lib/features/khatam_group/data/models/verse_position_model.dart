import '../../../quran/domain/entities/position.dart';

/// DTO `Position` untuk khatam bareng (`docs/api-contract.md` §3.20.0).
///
/// Strict camelCase, tanpa fallback key (`migration-api-contract-roadmap.md` §1).
class VersePositionModel extends Position {
  const VersePositionModel({
    required super.page,
    required super.surah,
    required super.verse,
    required super.juz,
    required super.surahNameId,
    required super.surahNameArabic,
  });

  factory VersePositionModel.fromJson(Map<String, dynamic> json) {
    return VersePositionModel(
      page: json['page'] as int? ?? 0,
      surah: json['surah'] as int? ?? 0,
      verse: json['verse'] as int? ?? 0,
      juz: json['juz'] as int? ?? 0,
      surahNameId: json['surahNameId'] as String? ?? '',
      surahNameArabic: json['surahNameArabic'] as String? ?? '',
    );
  }

  /// `null`-safe parser: `start`/`end` boleh `null` di wire.
  static VersePositionModel? tryFromJson(Object? raw) {
    if (raw is Map<String, dynamic>) {
      return VersePositionModel.fromJson(raw);
    }
    return null;
  }
}

import '../../domain/entities/saved_verse.dart';

class SavedVerseModel extends SavedVerse {
  const SavedVerseModel({
    required super.id,
    required super.surahNumber,
    required super.verseNumber,
    required super.verseKey,
    required super.pageNumber,
    required super.juzNumber,
    required super.surahName,
    required super.type,
    super.note,
    super.textUthmani,
    super.textIndopak,
    super.textImlaei,
    super.translationId,
    super.translationEn,
    super.transliteration,
    required super.createdAt,
    required super.updatedAt,
  });

  factory SavedVerseModel.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'favorite';
    final parsedType = typeStr == 'bookmark'
        ? SavedVerseType.bookmark
        : SavedVerseType.favorite;

    return SavedVerseModel(
      id: json['id'] as String,
      surahNumber: json['surahNumber'] as int,
      verseNumber: json['verseNumber'] as int,
      verseKey:
          json['verseKey'] as String? ??
          '${json['surahNumber']}:${json['verseNumber']}',
      pageNumber: json['pageNumber'] as int? ?? 1,
      juzNumber: json['juzNumber'] as int? ?? 1,
      surahName: json['surahName'] as String? ?? '',
      type: parsedType,
      note: json['note'] as String?,
      textUthmani: json['textUthmani'] as String? ?? '',
      textIndopak: json['textIndopak'] as String? ?? '',
      textImlaei: json['textImlaei'] as String? ?? '',
      translationId: json['translationId'] as String? ?? '',
      translationEn: json['translationEn'] as String? ?? '',
      transliteration: json['transliteration'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'surahNumber': surahNumber,
    'verseNumber': verseNumber,
    'verseKey': verseKey,
    'pageNumber': pageNumber,
    'juzNumber': juzNumber,
    'surahName': surahName,
    'type': type == SavedVerseType.bookmark ? 'bookmark' : 'favorite',
    'note': note,
    'textUthmani': textUthmani,
    'textIndopak': textIndopak,
    'textImlaei': textImlaei,
    'translationId': translationId,
    'translationEn': translationEn,
    'transliteration': transliteration,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

class ToggleFavoriteResultModel extends ToggleFavoriteResult {
  const ToggleFavoriteResultModel({
    super.id,
    required super.isFavorite,
    required super.surahNumber,
    required super.verseNumber,
  });

  factory ToggleFavoriteResultModel.fromJson(Map<String, dynamic> json) {
    return ToggleFavoriteResultModel(
      id: json['id'] as String?,
      isFavorite: json['isFavorite'] as bool? ?? false,
      surahNumber: json['surahNumber'] as int,
      verseNumber: json['verseNumber'] as int,
    );
  }
}

class SurahSavedStatusModel extends SurahSavedStatus {
  const SurahSavedStatusModel({
    required super.surahNumber,
    required super.favorites,
    required super.bookmarked,
  });

  factory SurahSavedStatusModel.fromJson(Map<String, dynamic> json) {
    final rawFavorites = json['favorites'] as List<dynamic>? ?? [];
    final rawBookmarked = json['bookmarked'] as List<dynamic>? ?? [];

    return SurahSavedStatusModel(
      surahNumber: json['surahNumber'] as int? ?? 0,
      favorites: rawFavorites.map((e) => e as int).toList(),
      bookmarked: rawBookmarked.map((e) => e as int).toList(),
    );
  }
}

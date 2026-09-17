import 'package:equatable/equatable.dart';

enum SavedVerseType { favorite, bookmark }

class SavedVerse extends Equatable {
  final String id;
  final int surahNumber;
  final int verseNumber;
  final String verseKey;
  final int pageNumber;
  final int juzNumber;
  final String surahName;
  final SavedVerseType type;
  final String? note;
  final String textUthmani;
  final String textIndopak;
  final String textImlaei;
  final String translationId;
  final String translationEn;
  final String transliteration;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SavedVerse({
    required this.id,
    required this.surahNumber,
    required this.verseNumber,
    required this.verseKey,
    required this.pageNumber,
    required this.juzNumber,
    required this.surahName,
    required this.type,
    this.note,
    this.textUthmani = '',
    this.textIndopak = '',
    this.textImlaei = '',
    this.translationId = '',
    this.translationEn = '',
    this.transliteration = '',
    required this.createdAt,
    required this.updatedAt,
  });

  SavedVerse copyWith({
    String? id,
    int? surahNumber,
    int? verseNumber,
    String? verseKey,
    int? pageNumber,
    int? juzNumber,
    String? surahName,
    SavedVerseType? type,
    String? note,
    String? textUthmani,
    String? textIndopak,
    String? textImlaei,
    String? translationId,
    String? translationEn,
    String? transliteration,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavedVerse(
      id: id ?? this.id,
      surahNumber: surahNumber ?? this.surahNumber,
      verseNumber: verseNumber ?? this.verseNumber,
      verseKey: verseKey ?? this.verseKey,
      pageNumber: pageNumber ?? this.pageNumber,
      juzNumber: juzNumber ?? this.juzNumber,
      surahName: surahName ?? this.surahName,
      type: type ?? this.type,
      note: note ?? this.note,
      textUthmani: textUthmani ?? this.textUthmani,
      textIndopak: textIndopak ?? this.textIndopak,
      textImlaei: textImlaei ?? this.textImlaei,
      translationId: translationId ?? this.translationId,
      translationEn: translationEn ?? this.translationEn,
      transliteration: transliteration ?? this.transliteration,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    surahNumber,
    verseNumber,
    verseKey,
    pageNumber,
    juzNumber,
    surahName,
    type,
    note,
    textUthmani,
    textIndopak,
    textImlaei,
    translationId,
    translationEn,
    transliteration,
    createdAt,
    updatedAt,
  ];
}

class ToggleFavoriteResult extends Equatable {
  final String? id;
  final bool isFavorite;
  final int surahNumber;
  final int verseNumber;

  const ToggleFavoriteResult({
    this.id,
    required this.isFavorite,
    required this.surahNumber,
    required this.verseNumber,
  });

  @override
  List<Object?> get props => [id, isFavorite, surahNumber, verseNumber];
}

class SurahSavedStatus extends Equatable {
  final int surahNumber;
  final List<int> favorites;
  final List<int> bookmarked;

  const SurahSavedStatus({
    required this.surahNumber,
    required this.favorites,
    required this.bookmarked,
  });

  @override
  List<Object?> get props => [surahNumber, favorites, bookmarked];
}

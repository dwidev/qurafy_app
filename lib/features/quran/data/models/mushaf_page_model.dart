import '../../domain/entities/mushaf_page.dart';
import 'verse_model.dart';

/// DTO kata mushaf — extends domain entity, menambah deserialisasi JSON.
class MushafWordModel extends MushafWord {
  const MushafWordModel({
    required super.wordId,
    required super.text,
    super.textUthmaniTajweed,
    super.translation,
    required super.verseKey,
    super.verseId,
    required super.surahId,
    super.ayahNumber,
    required super.positionInLine,
    super.positionInPage,
    super.positionInVerse,
    required super.charType,
    required super.pageNumber,
    required super.lineNumber,
  });

  factory MushafWordModel.fromJson(Map<String, dynamic> json) {
    int? parsedAyah = (json['ayahNumber'] as num?)?.toInt();
    if (parsedAyah == null && json['verseKey'] is String) {
      final parts = (json['verseKey'] as String).split(':');
      if (parts.length >= 2) {
        parsedAyah = int.tryParse(parts[1]);
      }
    }

    return MushafWordModel(
      wordId: (json['wordId'] as num?)?.toInt() ?? 0,
      text: (json['text'] as String?) ?? '',
      textUthmaniTajweed: json['textUthmaniTajweed'] as String?,
      translation: _translation(json['translation']),
      verseKey: (json['verseKey'] as String?) ?? '',
      verseId: (json['verseId'] as num?)?.toInt(),
      surahId: (json['surahId'] as num?)?.toInt() ?? 0,
      ayahNumber: parsedAyah,
      positionInLine: (json['positionInLine'] as num?)?.toInt() ?? 0,
      positionInPage: (json['positionInPage'] as num?)?.toInt(),
      positionInVerse: (json['positionInVerse'] as num?)?.toInt(),
      charType: (json['charType'] as String?) ?? 'word',
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 0,
      lineNumber: (json['lineNumber'] as num?)?.toInt() ?? 0,
    );
  }

  /// Arti kata Indonesia (`textId`) dengan fallback Inggris (`text`).
  static String? _translation(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final id = (raw['textId'] as String?)?.trim();
    if (id != null && id.isNotEmpty) return id;
    final en = (raw['text'] as String?)?.trim();
    return en != null && en.isNotEmpty ? en : null;
  }
}

/// DTO baris mushaf.
class MushafLineModel extends MushafLine {
  const MushafLineModel({required super.lineNumber, required super.words});

  factory MushafLineModel.fromJson(Map<String, dynamic> json) {
    return MushafLineModel(
      lineNumber: (json['lineNumber'] as num?)?.toInt() ?? 0,
      words: (json['words'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MushafWordModel.fromJson)
          .toList(),
    );
  }
}

/// DTO ayat pada halaman mushaf — memuat audio + segmen timing per kata.
class MushafPageVerseModel extends MushafPageVerse {
  const MushafPageVerseModel({
    required super.verseKey,
    super.audio,
    super.translations,
  });

  factory MushafPageVerseModel.fromJson(Map<String, dynamic> json) {
    final audioJson = json['audio'];
    return MushafPageVerseModel(
      verseKey: (json['verseKey'] as String?) ?? '',
      audio: audioJson is Map<String, dynamic>
          ? VerseAudioModel.fromJson(audioJson)
          : null,
      translations: (json['translations'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(TranslationItemModel.fromJson)
          .toList(),
    );
  }
}

/// DTO surah yang muncul pada halaman mushaf.
class SurahOnPageModel extends SurahOnPage {
  const SurahOnPageModel({
    required super.id,
    required super.nameSimple,
    required super.nameArabic,
    required super.nameId,
    super.startVerse,
    super.endVerse,
  });

  factory SurahOnPageModel.fromJson(Map<String, dynamic> json) {
    return SurahOnPageModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameSimple: (json['nameSimple'] as String?) ?? '',
      nameArabic: (json['nameArabic'] as String?) ?? '',
      nameId: (json['nameId'] as String?) ?? '',
      startVerse: (json['startVerse'] as num?)?.toInt(),
      endVerse: (json['endVerse'] as num?)?.toInt(),
    );
  }
}

/// DTO halaman mushaf — extends domain [MushafPage].
class MushafPageModel extends MushafPage {
  const MushafPageModel({
    required super.pageNumber,
    required super.totalPages,
    required super.juzNumber,
    super.imageUrl,
    required super.surahsOnPage,
    required super.lines,
    super.verses,
  });

  factory MushafPageModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    return MushafPageModel(
      pageNumber: (data['pageNumber'] as num?)?.toInt() ?? 0,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 604,
      juzNumber: (data['juzNumber'] as num?)?.toInt() ?? 1,
      imageUrl: data['imageUrl'] as String?,
      surahsOnPage: (data['surahsOnPage'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SurahOnPageModel.fromJson)
          .toList(),
      lines: (data['lines'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MushafLineModel.fromJson)
          .toList(),
      verses: (data['verses'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MushafPageVerseModel.fromJson)
          .toList(),
    );
  }
}

/// Model data satu halaman mushaf dari respons API word-level per baris.
///
/// Dibuat defensif terhadap field null / opsional dari variasi respons backend.
class MushafWord {
  final int wordId;
  final String text;
  final String verseKey;
  final int? verseId;
  final int surahId;
  final int? ayahNumber;
  final int positionInLine;
  final int? positionInPage;
  final int? positionInVerse;
  final String charType;
  final int pageNumber;
  final int lineNumber;

  const MushafWord({
    required this.wordId,
    required this.text,
    required this.verseKey,
    this.verseId,
    required this.surahId,
    this.ayahNumber,
    required this.positionInLine,
    this.positionInPage,
    this.positionInVerse,
    required this.charType,
    required this.pageNumber,
    required this.lineNumber,
  });

  factory MushafWord.fromJson(Map<String, dynamic> json) {
    int? parsedAyah = (json['ayahNumber'] as num?)?.toInt();
    if (parsedAyah == null && json['verseKey'] is String) {
      final parts = (json['verseKey'] as String).split(':');
      if (parts.length >= 2) {
        parsedAyah = int.tryParse(parts[1]);
      }
    }

    return MushafWord(
      wordId: (json['wordId'] as num?)?.toInt() ?? 0,
      text: (json['text'] as String?) ?? '',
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

  /// Apakah word ini adalah penanda akhir ayat (`charType == "end"`).
  bool get isAyahEnd => charType == 'end';
}

class MushafLine {
  final int lineNumber;
  final List<MushafWord> words;

  const MushafLine({required this.lineNumber, required this.words});

  factory MushafLine.fromJson(Map<String, dynamic> json) {
    return MushafLine(
      lineNumber: (json['lineNumber'] as num?)?.toInt() ?? 0,
      words: (json['words'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MushafWord.fromJson)
          .toList(),
    );
  }
}

class SurahOnPage {
  final int id;
  final String nameSimple;
  final String nameArabic;
  final String nameId;
  final int? startVerse;
  final int? endVerse;

  const SurahOnPage({
    required this.id,
    required this.nameSimple,
    required this.nameArabic,
    required this.nameId,
    this.startVerse,
    this.endVerse,
  });

  factory SurahOnPage.fromJson(Map<String, dynamic> json) {
    return SurahOnPage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameSimple: (json['nameSimple'] as String?) ?? '',
      nameArabic: (json['nameArabic'] as String?) ?? '',
      nameId: (json['nameId'] as String?) ?? '',
      startVerse: (json['startVerse'] as num?)?.toInt(),
      endVerse: (json['endVerse'] as num?)?.toInt(),
    );
  }
}

class MushafPageData {
  final int pageNumber;
  final int totalPages;
  final int juzNumber;
  final String? imageUrl;
  final List<SurahOnPage> surahsOnPage;
  final List<MushafLine> lines;

  const MushafPageData({
    required this.pageNumber,
    required this.totalPages,
    required this.juzNumber,
    this.imageUrl,
    required this.surahsOnPage,
    required this.lines,
  });

  factory MushafPageData.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    return MushafPageData(
      pageNumber: (data['pageNumber'] as num?)?.toInt() ?? 0,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 604,
      juzNumber: (data['juzNumber'] as num?)?.toInt() ?? 1,
      imageUrl: data['imageUrl'] as String?,
      surahsOnPage: (data['surahsOnPage'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SurahOnPage.fromJson)
          .toList(),
      lines: (data['lines'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MushafLine.fromJson)
          .toList(),
    );
  }
}

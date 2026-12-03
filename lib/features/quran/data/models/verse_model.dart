import '../../domain/entities/verse.dart';

class AudioSegmentModel extends AudioSegment {
  const AudioSegmentModel({
    required super.wordPosition,
    required super.startMs,
    required super.endMs,
  });

  factory AudioSegmentModel.fromJson(dynamic json) {
    if (json is List && json.length >= 3) {
      return AudioSegmentModel(
        wordPosition: json[0] as int? ?? 0,
        startMs: json[1] as int? ?? 0,
        endMs: json[2] as int? ?? 0,
      );
    }
    return const AudioSegmentModel(wordPosition: 0, startMs: 0, endMs: 0);
  }

  List<int> toJson() => [wordPosition, startMs, endMs];
}

class VerseAudioModel extends VerseAudio {
  const VerseAudioModel({
    required super.url,
    super.audioUrl,
    super.segments = const [],
  });

  factory VerseAudioModel.fromJson(Map<String, dynamic> json) {
    final rawSegments = json['segments'] as List<dynamic>? ?? [];
    final parsedSegments = rawSegments
        .map((s) => AudioSegmentModel.fromJson(s))
        .toList();

    final url = json['url'] as String? ?? '';
    final audioUrl = json['audioUrl'] as String?;

    return VerseAudioModel(
      url: url,
      audioUrl: audioUrl,
      segments: parsedSegments,
    );
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    if (audioUrl != null) 'audioUrl': audioUrl,
    'segments': segments
        .map((s) => [s.wordPosition, s.startMs, s.endMs])
        .toList(),
  };
}

class TranslationItemModel extends TranslationItem {
  const TranslationItemModel({
    super.id = 0,
    required super.resourceId,
    super.language,
    super.name,
    super.author,
    super.attribution,
    required super.text,
  });

  factory TranslationItemModel.fromJson(Map<String, dynamic> json) {
    return TranslationItemModel(
      id: json['id'] as int? ?? 0,
      resourceId: json['resourceId'] as int? ?? 0,
      language: json['language'] as String?,
      name: json['name'] as String?,
      author: json['author'] as String?,
      attribution: json['attribution'] as String?,
      text: json['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'resourceId': resourceId,
    if (language != null) 'language': language,
    if (name != null) 'name': name,
    if (author != null) 'author': author,
    if (attribution != null) 'attribution': attribution,
    'text': text,
  };
}

class WordItemModel extends WordItem {
  const WordItemModel({
    required super.position,
    super.charTypeName,
    required super.textUthmani,
    super.textIndopak,
    super.translation,
    super.translationEn,
  });

  factory WordItemModel.fromJson(Map<String, dynamic> json) {
    String? transId;
    String? transEn;
    if (json['translation'] is Map<String, dynamic>) {
      final transMap = json['translation'] as Map<String, dynamic>;
      transId = transMap['textId'] as String?;
      transEn = transMap['text'] as String?;
    } else if (json['translation'] is String) {
      transId = json['translation'] as String;
    } else if (json['translationId'] is String) {
      transId = json['translationId'] as String;
    }

    // Sesuai docs/api-contract.md §2.3: Utamakan 'textId' (Indonesia), fallback ke 'text' (Inggris)
    final effectiveTranslation = (transId != null && transId.trim().isNotEmpty)
        ? transId.trim()
        : transEn?.trim();

    return WordItemModel(
      position: json['position'] as int? ?? 0,
      charTypeName: json['charTypeName'] as String?,
      textUthmani: json['textImlaei'] as String? ?? '',
      textIndopak: json['textIndopak'] as String? ?? '',
      translation: effectiveTranslation,
      translationEn: transEn?.trim(),
    );
  }

  Map<String, dynamic> toJson() => {
    'position': position,
    if (charTypeName != null) 'charTypeName': charTypeName,
    'textImlaei': textUthmani,
    if (textIndopak.isNotEmpty) 'textIndopak': textIndopak,
    if (translation != null || translationEn != null)
      'translation': {
        if (translationEn != null) 'text': translationEn,
        if (translation != null) 'textId': translation,
      },
  };
}

class VerseModel extends Verse {
  const VerseModel({
    required super.id,
    required super.verseNumber,
    required super.verseKey,
    required super.textUthmani,
    super.textUthmaniSimple,
    super.textUthmaniTajweed,
    super.textIndopak,
    super.textImlaei,
    super.textImlaeiSimple,
    super.qpcUthmaniHafs,
    super.transliteration,
    required super.pageNumber,
    required super.juzNumber,
    super.translations = const [],
    super.audio,
    super.words = const [],
    super.bismillahPre,
    super.surahName,
    super.surahNameArabic,
  });

  factory VerseModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int? ?? 0;
    final verseNumber = json['verseNumber'] as int? ?? 1;
    final verseKey = json['verseKey'] as String? ?? '1:$verseNumber';
    final textUthmani = json['textUthmani'] as String? ?? '';
    final textUthmaniSimple = json['textUthmaniSimple'] as String?;
    final textUthmaniTajweed = json['textUthmaniTajweed'] as String?;
    final textIndopak = json['textIndopak'] as String?;
    final textImlaei = json['textImlaei'] as String?;
    final textImlaeiSimple = json['textImlaeiSimple'] as String?;
    final qpcUthmaniHafs = json['qpcUthmaniHafs'] as String?;
    final transliteration = json['transliteration'] as String?;
    final bismillahPre = json['bismillahPre'] as bool?;
    final surahName = json['surahName'] as String?;
    final surahNameArabic = json['surahNameArabic'] as String?;

    final pageNumber = json['pageNumber'] as int? ?? 1;
    final juzNumber = json['juzNumber'] as int? ?? 1;

    final List<TranslationItem> parsedTranslations = [];
    if (json['translations'] is List) {
      for (final tr in json['translations'] as List) {
        if (tr is Map<String, dynamic>) {
          parsedTranslations.add(TranslationItemModel.fromJson(tr));
        } else if (tr is String) {
          parsedTranslations.add(
            TranslationItemModel(resourceId: 33, text: tr),
          );
        }
      }
    }

    VerseAudio? parsedAudio;
    if (json['audio'] is Map<String, dynamic>) {
      parsedAudio = VerseAudioModel.fromJson(
        json['audio'] as Map<String, dynamic>,
      );
    }

    final List<WordItem> parsedWords = [];
    if (json['words'] is List) {
      for (final w in json['words'] as List) {
        if (w is Map<String, dynamic>) {
          parsedWords.add(WordItemModel.fromJson(w));
        }
      }
    }

    return VerseModel(
      id: id,
      verseNumber: verseNumber,
      verseKey: verseKey,
      textUthmani: textUthmani,
      textUthmaniSimple: textUthmaniSimple,
      textUthmaniTajweed: textUthmaniTajweed,
      textIndopak: textIndopak,
      textImlaei: textImlaei,
      textImlaeiSimple: textImlaeiSimple,
      qpcUthmaniHafs: qpcUthmaniHafs,
      transliteration: transliteration,
      pageNumber: pageNumber,
      juzNumber: juzNumber,
      translations: parsedTranslations,
      audio: parsedAudio,
      words: parsedWords,
      bismillahPre: bismillahPre,
      surahName: surahName,
      surahNameArabic: surahNameArabic,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'verseNumber': verseNumber,
      'verseKey': verseKey,
      'textUthmani': textUthmani,
      if (textUthmaniSimple != null) 'textUthmaniSimple': textUthmaniSimple,
      if (textUthmaniTajweed != null) 'textUthmaniTajweed': textUthmaniTajweed,
      if (textIndopak != null) 'textIndopak': textIndopak,
      if (textImlaei != null) 'textImlaei': textImlaei,
      if (textImlaeiSimple != null) 'textImlaeiSimple': textImlaeiSimple,
      if (qpcUthmaniHafs != null) 'qpcUthmaniHafs': qpcUthmaniHafs,
      if (transliteration != null) 'transliteration': transliteration,
      if (bismillahPre != null) 'bismillahPre': bismillahPre,
      if (surahName != null) 'surahName': surahName,
      if (surahNameArabic != null) 'surahNameArabic': surahNameArabic,
      'pageNumber': pageNumber,
      'juzNumber': juzNumber,
      'translations': translations
          .map(
            (t) => t is TranslationItemModel
                ? t.toJson()
                : {
                    'id': t.id,
                    'resourceId': t.resourceId,
                    if (t.language != null) 'language': t.language,
                    if (t.name != null) 'name': t.name,
                    'text': t.text,
                  },
          )
          .toList(),
      if (audio != null)
        'audio': {
          'url': audio!.url,
          if (audio!.audioUrl != null) 'audioUrl': audio!.audioUrl,
          'segments': audio!.segments
              .map((s) => [s.wordPosition, s.startMs, s.endMs])
              .toList(),
        },
      'words': words
          .map(
            (w) => w is WordItemModel
                ? w.toJson()
                : {
                    'position': w.position,
                    if (w.charTypeName != null) 'charTypeName': w.charTypeName,
                    'textImlaei': w.textUthmani,
                    if (w.textIndopak.isNotEmpty) 'textIndopak': w.textIndopak,
                    if (w.translation != null || w.translationEn != null)
                      'translation': {
                        if (w.translationEn != null) 'text': w.translationEn,
                        if (w.translation != null) 'textId': w.translation,
                      },
                  },
          )
          .toList(),
    };
  }
}

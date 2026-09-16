import '../../domain/entities/verse.dart';

class AudioSegmentModel extends AudioSegment {
  const AudioSegmentModel({
    required super.wordPosition,
    required super.startMs,
    required super.endMs,
  });

  factory AudioSegmentModel.fromJson(dynamic json) {
    if (json is List) {
      // Handles 4-element [rawIndex, wordPos, startMs, endMs] or 3-element [wordPos, startMs, endMs]
      if (json.length >= 4) {
        return AudioSegmentModel(
          wordPosition: json[1] as int? ?? 0,
          startMs: json[2] as int? ?? 0,
          endMs: json[3] as int? ?? 0,
        );
      }
      return AudioSegmentModel(
        wordPosition: json.isNotEmpty ? (json[0] as int? ?? 0) : 0,
        startMs: json.length > 1 ? (json[1] as int? ?? 0) : 0,
        endMs: json.length > 2 ? (json[2] as int? ?? 0) : 0,
      );
    }
    if (json is Map<String, dynamic>) {
      return AudioSegmentModel(
        wordPosition:
            json['word_position'] as int? ?? json['wordPosition'] as int? ?? 0,
        startMs: json['start_ms'] as int? ?? json['startMs'] as int? ?? 0,
        endMs: json['end_ms'] as int? ?? json['endMs'] as int? ?? 0,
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
    final parsedSegments = rawSegments.map((s) {
      return AudioSegmentModel.fromJson(s);
    }).toList();

    final url = json['url'] as String? ?? json['audio_url'] as String? ?? '';
    final audioUrl =
        (json['audioUrl'] ?? json['audio_url'] ?? json['audio_url_full'])
            as String?;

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
    required super.id,
    required super.resourceId,
    required super.text,
  });

  factory TranslationItemModel.fromJson(Map<String, dynamic> json) {
    return TranslationItemModel(
      id: json['id'] as int? ?? 0,
      resourceId:
          json['resource_id'] as int? ?? json['resourceId'] as int? ?? 0,
      text: json['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'resource_id': resourceId,
    'text': text,
  };
}

class WordItemModel extends WordItem {
  const WordItemModel({
    required super.id,
    required super.position,
    required super.textUthmani,
    super.transliteration,
    super.translation,
  });

  factory WordItemModel.fromJson(Map<String, dynamic> json) {
    String? translit;
    if (json['transliteration'] is Map<String, dynamic>) {
      translit =
          (json['transliteration'] as Map<String, dynamic>)['text'] as String?;
    } else if (json['transliteration'] is String) {
      translit = json['transliteration'] as String;
    }

    String? trans;
    if (json['translation'] is Map<String, dynamic>) {
      trans = (json['translation'] as Map<String, dynamic>)['text'] as String?;
    } else if (json['translation'] is String) {
      trans = json['translation'] as String;
    }

    return WordItemModel(
      id: json['id'] as int? ?? 0,
      position: json['position'] as int? ?? 0,
      textUthmani:
          json['text_uthmani'] as String? ?? json['text'] as String? ?? '',
      transliteration: translit,
      translation: trans,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'position': position,
    'text_uthmani': textUthmani,
    if (transliteration != null) 'transliteration': {'text': transliteration},
    if (translation != null) 'translation': {'text': translation},
  };
}

class VerseModel extends Verse {
  const VerseModel({
    required super.id,
    required super.verseNumber,
    required super.verseKey,
    required super.textUthmani,
    required super.pageNumber,
    required super.juzNumber,
    super.translations = const [],
    super.audio,
    super.words = const [],
  });

  factory VerseModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int? ?? 0;
    final verseNumber =
        json['verse_number'] as int? ?? json['verseNumber'] as int? ?? 1;
    final verseKey =
        json['verse_key'] as String? ??
        json['verseKey'] as String? ??
        '1:$verseNumber';
    final textUthmani =
        json['text_uthmani'] as String? ??
        json['text'] as String? ??
        json['textUthmani'] as String? ??
        '';

    final pageNumber =
        json['page_number'] as int? ??
        json['page'] as int? ??
        json['pageNumber'] as int? ??
        1;
    final juzNumber =
        json['juz_number'] as int? ??
        json['juz'] as int? ??
        json['juzNumber'] as int? ??
        1;

    final List<TranslationItem> parsedTranslations = [];
    if (json['translations'] is List) {
      for (final tr in json['translations'] as List) {
        if (tr is Map<String, dynamic>) {
          parsedTranslations.add(TranslationItemModel.fromJson(tr));
        } else if (tr is String) {
          parsedTranslations.add(
            TranslationItemModel(id: 0, resourceId: 33, text: tr),
          );
        }
      }
    } else if (json['translation'] is String) {
      parsedTranslations.add(
        TranslationItemModel(
          id: 0,
          resourceId: 33,
          text: json['translation'] as String,
        ),
      );
    }

    VerseAudio? parsedAudio;
    if (json['audio'] is Map<String, dynamic>) {
      parsedAudio = VerseAudioModel.fromJson(
        json['audio'] as Map<String, dynamic>,
      );
    } else if (json['audio_url'] is String || json['audioUrl'] is String) {
      final url = (json['audio_url'] ?? json['audioUrl']) as String;
      parsedAudio = VerseAudioModel(url: url, audioUrl: url);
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
      pageNumber: pageNumber,
      juzNumber: juzNumber,
      translations: parsedTranslations,
      audio: parsedAudio,
      words: parsedWords,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'verseNumber': verseNumber,
      'verseKey': verseKey,
      'textUthmani': textUthmani,
      'pageNumber': pageNumber,
      'juzNumber': juzNumber,
      'translations': translations
          .map((t) => {'id': t.id, 'resource_id': t.resourceId, 'text': t.text})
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
            (w) => {
              'id': w.id,
              'position': w.position,
              'text_uthmani': w.textUthmani,
              if (w.transliteration != null)
                'transliteration': {'text': w.transliteration},
              if (w.translation != null) 'translation': {'text': w.translation},
            },
          )
          .toList(),
    };
  }
}

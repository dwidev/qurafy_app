import 'package:equatable/equatable.dart';

import '../../../../core/data/quran_data.dart';
import '../../../khatam/domain/entities/reading_position.dart';

class AudioSegment extends Equatable {
  final int wordPosition;
  final int startMs;
  final int endMs;

  const AudioSegment({
    required this.wordPosition,
    required this.startMs,
    required this.endMs,
  });

  @override
  List<Object?> get props => [wordPosition, startMs, endMs];
}

class VerseAudio extends Equatable {
  final String url;
  final String? audioUrl;
  final List<AudioSegment> segments;

  const VerseAudio({
    required this.url,
    this.audioUrl,
    this.segments = const [],
  });

  @override
  List<Object?> get props => [url, audioUrl, segments];
}

class TranslationItem extends Equatable {
  final int id;
  final int resourceId;
  final String text;

  const TranslationItem({
    required this.id,
    required this.resourceId,
    required this.text,
  });

  @override
  List<Object?> get props => [id, resourceId, text];
}

class WordItem extends Equatable {
  final int id;
  final int position;
  final String textUthmani;
  final String? transliteration;
  final String? translation;

  const WordItem({
    required this.id,
    required this.position,
    required this.textUthmani,
    this.transliteration,
    this.translation,
  });

  @override
  List<Object?> get props => [
    id,
    position,
    textUthmani,
    transliteration,
    translation,
  ];
}

class Verse extends Equatable {
  final int id;
  final int verseNumber;
  final String verseKey;
  final String textUthmani;
  final int pageNumber;
  final int juzNumber;
  final List<TranslationItem> translations;
  final VerseAudio? audio;
  final List<WordItem> words;

  const Verse({
    required this.id,
    required this.verseNumber,
    required this.verseKey,
    required this.textUthmani,
    required this.pageNumber,
    required this.juzNumber,
    this.translations = const [],
    this.audio,
    this.words = const [],
  });

  int get surahNumber {
    final parts = verseKey.split(':');
    if (parts.isNotEmpty) {
      final parsed = int.tryParse(parts.first);
      if (parsed != null && parsed > 0) return parsed;
    }
    return 0;
  }

  // Indonesian translation (Kemenag resource_id 33 or first available)
  String get translationIndo {
    for (final t in translations) {
      if (t.resourceId == 33 && t.text.isNotEmpty) {
        return t.text.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
      }
    }
    for (final t in translations) {
      if (t.resourceId != 57 && t.text.isNotEmpty) {
        return t.text.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
      }
    }
    return '';
  }

  // Alias for backward compatibility
  String get translation => translationIndo;

  // Latin transliteration per ayat (resource_id 57)
  String get latinTransliteration {
    for (final t in translations) {
      if (t.resourceId == 57 && t.text.isNotEmpty) {
        return t.text.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
      }
    }
    return '';
  }

  // Streaming URL langsung dari verse.audio.url / verse.audio.audioUrl
  String? get fullAudioUrl {
    if (audio == null) return null;
    final directUrl = (audio!.audioUrl != null && audio!.audioUrl!.isNotEmpty)
        ? audio!.audioUrl!
        : audio!.url;

    return directUrl;
  }

  String? get audioUrl => fullAudioUrl;

  ReadingPosition toReadingPosition() {
    final surah = surahNumber;
    String? surahName;
    for (final s in quranSurahs) {
      if (s.number == surah) {
        surahName = s.name;
        break;
      }
    }

    return ReadingPosition(
      page: pageNumber,
      surah: surah,
      verse: verseNumber,
      juz: juzNumber,
      surahName: surahName,
    );
  }

  @override
  List<Object?> get props => [
    id,
    verseNumber,
    verseKey,
    textUthmani,
    pageNumber,
    juzNumber,
    translations,
    audio,
    words,
  ];
}

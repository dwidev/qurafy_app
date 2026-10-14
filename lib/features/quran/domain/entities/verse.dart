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
  final String? language;
  final String? name;
  final String text;

  const TranslationItem({
    this.id = 0,
    required this.resourceId,
    this.language,
    this.name,
    required this.text,
  });

  @override
  List<Object?> get props => [id, resourceId, language, name, text];
}

class WordItem extends Equatable {
  final int position;
  final String? charTypeName;
  final String textUthmani;
  final String? translation;

  const WordItem({
    required this.position,
    this.charTypeName,
    required this.textUthmani,
    this.translation,
  });

  @override
  List<Object?> get props => [position, charTypeName, textUthmani, translation];
}

class Verse extends Equatable {
  final int id;
  final int verseNumber;
  final String verseKey;
  final String textUthmani;
  final String? textUthmaniSimple;
  final String? textUthmaniTajweed;
  final String? textIndopak;
  final String? textImlaei;
  final String? textImlaeiSimple;
  final String? qpcUthmaniHafs;
  final String? transliteration;
  final int pageNumber;
  final int juzNumber;
  final List<TranslationItem> translations;
  final VerseAudio? audio;
  final List<WordItem> words;
  final bool? bismillahPre;
  final String? surahName;
  final String? surahNameArabic;

  const Verse({
    required this.id,
    required this.verseNumber,
    required this.verseKey,
    required this.textUthmani,
    this.textUthmaniSimple,
    this.textUthmaniTajweed,
    this.textIndopak,
    this.textImlaei,
    this.textImlaeiSimple,
    this.qpcUthmaniHafs,
    this.transliteration,
    required this.pageNumber,
    required this.juzNumber,
    this.translations = const [],
    this.audio,
    this.words = const [],
    this.bismillahPre,
    this.surahName,
    this.surahNameArabic,
  });

  int get surahNumber {
    final parts = verseKey.split(':');
    if (parts.isNotEmpty) {
      final parsed = int.tryParse(parts.first);
      if (parsed != null && parsed > 0) return parsed;
    }
    return 0;
  }

  String get translationIndo {
    for (final t in translations) {
      if ((t.resourceId == 33 || t.language == 'id') && t.text.isNotEmpty) {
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

  String get translation => translationIndo;

  String get latinTransliteration {
    if (transliteration != null && transliteration!.isNotEmpty) {
      return transliteration!;
    }
    for (final t in translations) {
      if (t.resourceId == 57 && t.text.isNotEmpty) {
        return t.text.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
      }
    }
    return '';
  }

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
    String? surahNameId;
    String? surahNameArabic;
    for (final s in quranSurahs) {
      if (s.number == surah) {
        surahNameId = s.name;
        surahNameArabic = s.arabicName;
        break;
      }
    }

    return ReadingPosition(
      page: pageNumber,
      surah: surah,
      verse: verseNumber,
      juz: juzNumber,
      surahNameId: surahNameId ?? '',
      surahNameArabic: surahNameArabic ?? '',
    );
  }

  @override
  List<Object?> get props => [
    id,
    verseNumber,
    verseKey,
    textUthmani,
    textUthmaniSimple,
    textUthmaniTajweed,
    textIndopak,
    textImlaei,
    textImlaeiSimple,
    qpcUthmaniHafs,
    transliteration,
    pageNumber,
    juzNumber,
    translations,
    audio,
    words,
    bismillahPre,
    surahName,
    surahNameArabic,
  ];
}

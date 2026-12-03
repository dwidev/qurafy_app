import 'package:equatable/equatable.dart';

import '../../../../core/data/quran_data.dart';
import 'position.dart';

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

  /// Penulis/lembaga penerjemah dari `quran.translation_resources`.
  final String? author;

  /// Teks atribusi lisensi dari server, ditampilkan apa adanya.
  final String? attribution;

  final String text;

  const TranslationItem({
    this.id = 0,
    required this.resourceId,
    this.language,
    this.name,
    this.author,
    this.attribution,
    required this.text,
  });

  /// Teks kredit yang ditampilkan: atribusi lisensi, lalu penulis, lalu nama
  /// resource. Kosong bila server tidak mengirim satu pun.
  String get credit {
    final attributionText = attribution?.trim() ?? '';
    if (attributionText.isNotEmpty) return attributionText;
    final authorText = author?.trim() ?? '';
    if (authorText.isNotEmpty) return authorText;
    return name?.trim() ?? '';
  }

  @override
  List<Object?> get props => [
    id,
    resourceId,
    language,
    name,
    author,
    attribution,
    text,
  ];
}

class WordItem extends Equatable {
  final int position;
  final String? charTypeName;

  /// Teks Uthmani/Imlaei — aman untuk font KFGQPC, Amiri, Scheherazade.
  /// Diisi dari `words[].textImlaei` (BE).
  final String textUthmani;

  /// Teks IndoPak — hanya untuk font `IndoPak Nastaleeq`.
  /// Diisi dari `words[].textIndopak` (BE). Boleh mengandung PUA penanda waqf.
  final String textIndopak;

  /// Terjemahan kata bahasa Indonesia (prioritas `textId`, fallback ke `text`).
  final String? translation;

  /// Terjemahan kata bahasa Inggris (`text`), jika tersedia.
  final String? translationEn;

  const WordItem({
    required this.position,
    this.charTypeName,
    required this.textUthmani,
    this.textIndopak = '',
    this.translation,
    this.translationEn,
  });

  /// Pilih varian teks sesuai preferensi font pengguna.
  ///
  /// BE mengirim kedua varian per kata (`textImlaei` + `textIndopak`), jadi
  /// mobile cukup memilih field — tidak perlu normalisasi/filter karakter.
  String textForFont(String? fontFamilyKey) {
    final isIndopak =
        fontFamilyKey == null || fontFamilyKey.toLowerCase() == 'indopak';
    if (isIndopak) {
      // Fallback ke Uthmani bila BE belum mengirim textIndopak.
      return textIndopak.isNotEmpty ? textIndopak : textUthmani;
    }
    return textUthmani;
  }

  @override
  List<Object?> get props => [
    position,
    charTypeName,
    textUthmani,
    textIndopak,
    translation,
    translationEn,
  ];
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

  /// Teks ayat utuh untuk preferensi font tertentu.
  ///
  /// `textImlaei` untuk font Uthmani/Amiri/Scheherazade (varian itu tidak
  /// memakai PUA maupun penanda waqf khusus IndoPak), `textIndopak` untuk
  /// preferensi `indopak`. Ada fallback berurutan bila BE belum mengirim
  /// salah satu field.
  String textForFont(String? fontFamilyKey) {
    final isIndopak =
        fontFamilyKey == null || fontFamilyKey.toLowerCase() == 'indopak';
    if (isIndopak) {
      if ((textIndopak ?? '').isNotEmpty) return textIndopak!;
      if ((qpcUthmaniHafs ?? '').isNotEmpty) return qpcUthmaniHafs!;
      return textUthmani;
    }
    if ((textImlaei ?? '').isNotEmpty) return textImlaei!;
    if (textUthmani.isNotEmpty) return textUthmani;
    return qpcUthmaniHafs ?? '';
  }

  /// Terjemahan yang benar-benar dipilih untuk ditampilkan.
  ///
  /// Prioritas: resource Indonesia (Kemenag, `resourceId` 33 atau `language`
  /// `id`), lalu resource apa pun selain transliterasi (57).
  TranslationItem? get displayedTranslation {
    for (final t in translations) {
      if ((t.resourceId == 33 || t.language == 'id') && t.text.isNotEmpty) {
        return t;
      }
    }
    for (final t in translations) {
      if (t.resourceId != 57 && t.text.isNotEmpty) return t;
    }
    return null;
  }

  String get translationIndo {
    final text = displayedTranslation?.text ?? '';
    return text.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
  }

  /// Kredit resource terjemahan yang sedang tampil, kosong bila tidak ada.
  String get translationCredit => displayedTranslation?.credit ?? '';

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

  Position toReadingPosition() {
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

    return Position(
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

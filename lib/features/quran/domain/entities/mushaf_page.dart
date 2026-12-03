import 'package:equatable/equatable.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/localization/app_language.dart';
import 'verse.dart';

/// Satu ayat (utuh atau terpotong) pada halaman mushaf, beserta audio murottal
/// qari terpilih. [audio] berisi `segments` per kata (`wordPosition` cocok
/// dengan [MushafWord.positionInVerse]) untuk animasi flowing word; `null` bila
/// qari tidak menyediakan timing.
class MushafPageVerse extends Equatable {
  final String verseKey;
  final VerseAudio? audio;
  final List<TranslationItem> translations;

  const MushafPageVerse({
    required this.verseKey,
    this.audio,
    this.translations = const [],
  });

  int get verseNumber {
    final parts = verseKey.split(':');
    return parts.length >= 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
  }

  /// Terjemahan untuk bahasa aplikasi aktif, memakai pemilihan yang sama
  /// dengan reader (`selectTranslation`).
  TranslationItem? displayedTranslation(AppLanguage language) =>
      selectTranslation(translations, language);

  String translationIndo(AppLanguage language) {
    final text = displayedTranslation(language)?.text ?? '';
    return text.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
  }

  /// Kredit resource terjemahan yang sedang tampil, kosong bila tidak ada.
  String translationCredit(AppLanguage language) =>
      displayedTranslation(language)?.credit ?? '';

  /// Merakit [Verse] kanonik untuk subsistem audio dari data ayat halaman.
  ///
  /// `textUthmani` dibiarkan kosong: jalur audio hanya membaca `verseKey` dan
  /// `audio`, tidak pernah teks.
  Verse toVerse({required int pageNumber, required int juzNumber}) {
    final parts = verseKey.split(':');
    final surah = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 0) : 0;
    String? surahName;
    String? surahNameArabic;
    for (final s in quranSurahs) {
      if (s.number == surah) {
        surahName = s.name;
        surahNameArabic = s.arabicName;
        break;
      }
    }
    return Verse(
      id: surah * 1000 + verseNumber,
      verseNumber: verseNumber,
      verseKey: verseKey,
      textUthmani: '',
      pageNumber: pageNumber,
      juzNumber: juzNumber,
      audio: audio,
      surahName: surahName,
      surahNameArabic: surahNameArabic,
    );
  }

  @override
  List<Object?> get props => [verseKey, audio, translations];
}

/// Satu kata pada halaman mushaf (domain entity, pure Dart).
class MushafWord extends Equatable {
  final int wordId;
  final String text;

  /// Teks Uthmani kata ini dengan markup tajwid inline
  /// (`<rule class=...>...</rule>`). Bila diisi, ia **menggantikan** [text] saat
  /// mode tajwid aktif — skripnya berbeda (Uthmani vs Imlaei), jadi keduanya
  /// tidak boleh dirender bersebelahan.
  final String? textUthmaniTajweed;

  /// Arti kata bahasa Indonesia (`translation.textId`, fallback `translation.text`).
  final String? translation;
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
    this.textUthmaniTajweed,
    this.translation,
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

  /// Apakah word ini adalah penanda akhir ayat (`charType == "end"`).
  bool get isAyahEnd => charType == 'end';

  @override
  List<Object?> get props => [
    wordId,
    text,
    textUthmaniTajweed,
    translation,
    verseKey,
    verseId,
    surahId,
    ayahNumber,
    positionInLine,
    positionInPage,
    positionInVerse,
    charType,
    pageNumber,
    lineNumber,
  ];
}

/// Satu baris mushaf (15 baris per halaman standar Madinah).
class MushafLine extends Equatable {
  final int lineNumber;
  final List<MushafWord> words;

  const MushafLine({required this.lineNumber, required this.words});

  @override
  List<Object?> get props => [lineNumber, words];
}

/// Info surah yang muncul pada satu halaman mushaf.
class SurahOnPage extends Equatable {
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

  @override
  List<Object?> get props => [
    id,
    nameSimple,
    nameArabic,
    nameId,
    startVerse,
    endVerse,
  ];
}

/// Data satu halaman mushaf Madinah (halaman 1–604).
class MushafPage extends Equatable {
  final int pageNumber;
  final int totalPages;
  final int juzNumber;
  final String? imageUrl;
  final List<SurahOnPage> surahsOnPage;
  final List<MushafLine> lines;
  final List<MushafPageVerse> verses;

  const MushafPage({
    required this.pageNumber,
    required this.totalPages,
    required this.juzNumber,
    this.imageUrl,
    required this.surahsOnPage,
    required this.lines,
    this.verses = const [],
  });

  /// Merakit teks satu ayat dari kata-kata milik halaman ini.
  ///
  /// Mengembalikan `null` bila penanda akhir ayat tidak ada di halaman, artinya
  /// ayat itu terpotong dan teksnya tidak lengkap.
  String? ayahText(int surahId, int ayahNumber) {
    final parts = <String>[];
    var foundEnd = false;

    for (final line in lines) {
      for (final word in line.words) {
        if (word.surahId != surahId) continue;
        if (word.ayahNumber != ayahNumber) continue;
        if (word.isAyahEnd) {
          foundEnd = true;
          continue;
        }
        parts.add(word.text);
      }
    }

    if (!foundEnd || parts.isEmpty) return null;
    return parts.join(' ');
  }

  /// Kredit terjemahan halaman ini — semua ayat memakai resource yang sama,
  /// jadi cukup satu baris per halaman. Kosong bila tidak ada yang dikirim.
  String translationCredit(AppLanguage language) {
    for (final verse in verses) {
      final credit = verse.translationCredit(language);
      if (credit.isNotEmpty) return credit;
    }
    return '';
  }

  /// Terjemahan lengkap ayat dari `verses[]`, atau `null` bila tidak tersedia.
  ///
  /// Terjemahan berlaku untuk ayat utuh meski ayat terpotong di batas halaman.
  String? ayahTranslation(int surahId, int ayahNumber, AppLanguage language) {
    final key = '$surahId:$ayahNumber';
    for (final verse in verses) {
      if (verse.verseKey != key) continue;
      final translation = verse.translationIndo(language);
      return translation.isEmpty ? null : translation;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    pageNumber,
    totalPages,
    juzNumber,
    imageUrl,
    surahsOnPage,
    lines,
    verses,
  ];

  /// Menghasilkan 15 slot baris fisik standar mushaf Madinah (baris 1 s.d. 15).
  ///
  /// Menempatkan baris ayat pada [lineNumber]-nya masing-masing. Baris jeda
  /// antarsurah secara deterministik dipetakan menjadi banner info surah
  /// dan kaligrafi Bismillah pembuka surah.
  List<MushafPageSlot> resolve15Slots() {
    final Map<int, MushafLine> lineMap = {
      for (final l in lines) l.lineNumber: l,
    };

    final slots = <MushafPageSlot>[];

    for (int slotNum = 1; slotNum <= 15; slotNum++) {
      final existingLine = lineMap[slotNum];
      if (existingLine != null) {
        slots.add(
          MushafPageSlot(
            lineNumber: slotNum,
            type: MushafSlotType.verse,
            line: existingLine,
            surahId: existingLine.words.firstOrNull?.surahId,
          ),
        );
        continue;
      }

      final nextLine = lines.where((l) => l.lineNumber > slotNum).firstOrNull;

      if (nextLine != null) {
        final nextSurahId = nextLine.words.firstOrNull?.surahId ?? 1;

        if (nextSurahId == 9 || nextSurahId == 1) {
          if (slotNum == nextLine.lineNumber - 1) {
            slots.add(
              MushafPageSlot(
                lineNumber: slotNum,
                type: MushafSlotType.surahHeader,
                surahId: nextSurahId,
              ),
            );
          } else {
            slots.add(
              MushafPageSlot(lineNumber: slotNum, type: MushafSlotType.blank),
            );
          }
        } else if (slotNum == nextLine.lineNumber - 1) {
          slots.add(
            MushafPageSlot(
              lineNumber: slotNum,
              type: MushafSlotType.bismillah,
              surahId: nextSurahId,
            ),
          );
        } else if (slotNum == nextLine.lineNumber - 2) {
          slots.add(
            MushafPageSlot(
              lineNumber: slotNum,
              type: MushafSlotType.surahHeader,
              surahId: nextSurahId,
            ),
          );
        } else {
          slots.add(
            MushafPageSlot(lineNumber: slotNum, type: MushafSlotType.blank),
          );
        }
      } else {
        slots.add(
          MushafPageSlot(lineNumber: slotNum, type: MushafSlotType.blank),
        );
      }
    }

    return slots;
  }
}

/// Jenis isi pada satu slot baris mushaf Madinah.
enum MushafSlotType { verse, surahHeader, bismillah, blank }

/// Representasi slot baris pada halaman 15 baris mushaf Madinah.
class MushafPageSlot extends Equatable {
  final int lineNumber;
  final MushafSlotType type;
  final MushafLine? line;
  final int? surahId;

  const MushafPageSlot({
    required this.lineNumber,
    required this.type,
    this.line,
    this.surahId,
  });

  @override
  List<Object?> get props => [lineNumber, type, line, surahId];
}

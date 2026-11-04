import 'package:equatable/equatable.dart';

/// Satu kata pada halaman mushaf (domain entity, pure Dart).
class MushafWord extends Equatable {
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

  /// Apakah word ini adalah penanda akhir ayat (`charType == "end"`).
  bool get isAyahEnd => charType == 'end';

  @override
  List<Object?> get props => [
    wordId,
    text,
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

  const MushafPage({
    required this.pageNumber,
    required this.totalPages,
    required this.juzNumber,
    this.imageUrl,
    required this.surahsOnPage,
    required this.lines,
  });

  @override
  List<Object?> get props => [
    pageNumber,
    totalPages,
    juzNumber,
    imageUrl,
    surahsOnPage,
    lines,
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

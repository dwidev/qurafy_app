import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';

void main() {
  MushafWord createWord({
    required int wordId,
    required int surahId,
    required int lineNumber,
    String text = 'كلمة',
  }) {
    return MushafWord(
      wordId: wordId,
      text: text,
      verseKey: '$surahId:1',
      surahId: surahId,
      positionInLine: 1,
      charType: 'word',
      pageNumber: 1,
      lineNumber: lineNumber,
    );
  }

  MushafLine createLine(int lineNumber, int surahId) {
    return MushafLine(
      lineNumber: lineNumber,
      words: [
        createWord(
          wordId: lineNumber * 100,
          surahId: surahId,
          lineNumber: lineNumber,
        ),
      ],
    );
  }

  group('MushafPage.resolve15Slots', () {
    test('returns exactly 15 verse slots when all lines 1..15 are present', () {
      final page = MushafPage(
        pageNumber: 30,
        totalPages: 604,
        juzNumber: 2,
        surahsOnPage: const [
          SurahOnPage(
            id: 2,
            nameSimple: 'Al-Baqarah',
            nameArabic: 'البقرة',
            nameId: 'Sapi Betina',
          ),
        ],
        lines: [for (int i = 1; i <= 15; i++) createLine(i, 2)],
      );

      final slots = page.resolve15Slots();

      expect(slots.length, 15);
      for (int i = 0; i < 15; i++) {
        expect(slots[i].lineNumber, i + 1);
        expect(slots[i].type, MushafSlotType.verse);
        expect(slots[i].surahId, 2);
      }
    });

    test('resolves surah header on line 7 and bismillah on line 8 for page 534 transition (6 to 9)', () {
      final page = MushafPage(
        pageNumber: 534,
        totalPages: 604,
        juzNumber: 27,
        surahsOnPage: const [
          SurahOnPage(
            id: 55,
            nameSimple: 'Ar-Rahman',
            nameArabic: 'الرحمن',
            nameId: 'Yang Maha Pengasih',
          ),
          SurahOnPage(
            id: 56,
            nameSimple: "Al-Waqi'ah",
            nameArabic: 'الواقعة',
            nameId: 'Hari Kiamat',
          ),
        ],
        lines: [
          for (int i = 1; i <= 6; i++) createLine(i, 55),
          for (int i = 9; i <= 15; i++) createLine(i, 56),
        ],
      );

      final slots = page.resolve15Slots();

      expect(slots.length, 15);

      for (int i = 0; i < 6; i++) {
        expect(slots[i].lineNumber, i + 1);
        expect(slots[i].type, MushafSlotType.verse);
        expect(slots[i].surahId, 55);
      }

      expect(slots[6].lineNumber, 7);
      expect(slots[6].type, MushafSlotType.surahHeader);
      expect(slots[6].surahId, 56);

      expect(slots[7].lineNumber, 8);
      expect(slots[7].type, MushafSlotType.bismillah);
      expect(slots[7].surahId, 56);

      for (int i = 8; i < 15; i++) {
        expect(slots[i].lineNumber, i + 1);
        expect(slots[i].type, MushafSlotType.verse);
        expect(slots[i].surahId, 56);
      }
    });

    test(
      'resolves surah header on line 1 and bismillah on line 2 for page 2',
      () {
        final page = MushafPage(
          pageNumber: 2,
          totalPages: 604,
          juzNumber: 1,
          surahsOnPage: const [
            SurahOnPage(
              id: 2,
              nameSimple: 'Al-Baqarah',
              nameArabic: 'البقرة',
              nameId: 'Sapi Betina',
            ),
          ],
          lines: [for (int i = 3; i <= 15; i++) createLine(i, 2)],
        );

        final slots = page.resolve15Slots();

        expect(slots.length, 15);
        expect(slots[0].lineNumber, 1);
        expect(slots[0].type, MushafSlotType.surahHeader);
        expect(slots[0].surahId, 2);

        expect(slots[1].lineNumber, 2);
        expect(slots[1].type, MushafSlotType.bismillah);
        expect(slots[1].surahId, 2);

        for (int i = 2; i < 15; i++) {
          expect(slots[i].lineNumber, i + 1);
          expect(slots[i].type, MushafSlotType.verse);
          expect(slots[i].surahId, 2);
        }
      },
    );

    test(
      'resolves surah header without bismillah for Surah At-Taubah (surah 9)',
      () {
        final page = MushafPage(
          pageNumber: 187,
          totalPages: 604,
          juzNumber: 10,
          surahsOnPage: const [
            SurahOnPage(
              id: 8,
              nameSimple: 'Al-Anfal',
              nameArabic: 'الأنفال',
              nameId: 'Rampasan Perang',
            ),
            SurahOnPage(
              id: 9,
              nameSimple: 'At-Tawbah',
              nameArabic: 'التوبة',
              nameId: 'Pengampunan',
            ),
          ],
          lines: [
            for (int i = 1; i <= 10; i++) createLine(i, 8),
            for (int i = 12; i <= 15; i++) createLine(i, 9),
          ],
        );

        final slots = page.resolve15Slots();

        expect(slots.length, 15);
        expect(slots[10].lineNumber, 11);
        expect(slots[10].type, MushafSlotType.surahHeader);
        expect(slots[10].surahId, 9);

        for (int i = 11; i < 15; i++) {
          expect(slots[i].lineNumber, i + 1);
          expect(slots[i].type, MushafSlotType.verse);
          expect(slots[i].surahId, 9);
        }
      },
    );

    test('resolves single surah header without duplication when lines start at line 9 (Al-Fatihah page 1)', () {
      final page = MushafPage(
        pageNumber: 1,
        totalPages: 604,
        juzNumber: 1,
        surahsOnPage: const [
          SurahOnPage(
            id: 1,
            nameSimple: 'Al-Fatihah',
            nameArabic: 'الفاتحة',
            nameId: 'Pembukaan',
          ),
        ],
        lines: [for (int i = 9; i <= 15; i++) createLine(i, 1)],
      );

      final slots = page.resolve15Slots();

      expect(slots.length, 15);
      for (int i = 0; i < 7; i++) {
        expect(slots[i].type, MushafSlotType.blank);
      }
      expect(slots[7].lineNumber, 8);
      expect(slots[7].type, MushafSlotType.surahHeader);
      expect(slots[7].surahId, 1);

      for (int i = 8; i < 15; i++) {
        expect(slots[i].lineNumber, i + 1);
        expect(slots[i].type, MushafSlotType.verse);
        expect(slots[i].surahId, 1);
      }
    });
  });
}

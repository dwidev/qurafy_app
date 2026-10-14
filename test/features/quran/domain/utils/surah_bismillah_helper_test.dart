import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/domain/entities/schedule_verses.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';
import 'package:qurafy_app/features/quran/domain/utils/surah_bismillah_helper.dart';

Verse _verse({
  required int surah,
  required int verse,
  bool? bismillahPre,
  String? surahName,
  String? surahNameArabic,
}) {
  return Verse(
    id: verse,
    verseNumber: verse,
    verseKey: '$surah:$verse',
    textUthmani: 'text',
    pageNumber: 1,
    juzNumber: 1,
    bismillahPre: bismillahPre,
    surahName: surahName,
    surahNameArabic: surahNameArabic,
  );
}

NextVerse _nextVerse({
  required int surah,
  required int verse,
  bool? bismillahPre,
  String surahName = 'Surah',
}) {
  return NextVerse(
    page: 1,
    surah: surah,
    verse: verse,
    juz: 1,
    surahName: surahName,
    textUthmani: 'text',
    bismillahPre: bismillahPre,
  );
}

void main() {
  group('isSurahTransition', () {
    test('false for first verse (no header duplicated at top)', () {
      final verses = [_verse(surah: 2, verse: 1, bismillahPre: true)];
      expect(SurahBismillahHelper.isSurahTransition(verses, 0), isFalse);
    });

    test('false while staying in the same surah', () {
      final verses = [_verse(surah: 2, verse: 1), _verse(surah: 2, verse: 2)];
      expect(SurahBismillahHelper.isSurahTransition(verses, 1), isFalse);
    });

    test('true when crossing into a new surah', () {
      final verses = [_verse(surah: 2, verse: 286), _verse(surah: 3, verse: 1)];
      expect(SurahBismillahHelper.isSurahTransition(verses, 1), isTrue);
    });

    test('false for out-of-range index', () {
      final verses = [_verse(surah: 2, verse: 1)];
      expect(SurahBismillahHelper.isSurahTransition(verses, 5), isFalse);
    });
  });

  group('shouldShowBismillah (murni dari bismillahPre API)', () {
    test('true when API sends bismillahPre = true', () {
      expect(
        SurahBismillahHelper.shouldShowBismillah(
          _verse(surah: 2, verse: 1, bismillahPre: true),
        ),
        isTrue,
      );
    });

    test('false when API sends bismillahPre = false', () {
      expect(
        SurahBismillahHelper.shouldShowBismillah(
          _verse(surah: 3, verse: 1, bismillahPre: false),
        ),
        isFalse,
      );
    });

    test('false when bismillahPre is null (no fallback)', () {
      expect(
        SurahBismillahHelper.shouldShowBismillah(_verse(surah: 2, verse: 1)),
        isFalse,
      );
    });
  });

  group('shouldShowBismillahForNextVerse', () {
    test('true only when next verse opens a new surah and API says true', () {
      final verses = [_verse(surah: 2, verse: 286)];
      expect(
        SurahBismillahHelper.shouldShowBismillahForNextVerse(
          verses,
          _nextVerse(surah: 3, verse: 1, bismillahPre: true),
        ),
        isTrue,
      );
    });

    test('false when next verse is same surah', () {
      final verses = [_verse(surah: 2, verse: 141)];
      expect(
        SurahBismillahHelper.shouldShowBismillahForNextVerse(
          verses,
          _nextVerse(surah: 2, verse: 142, bismillahPre: true),
        ),
        isFalse,
      );
    });

    test('false when API bismillahPre is false', () {
      final verses = [_verse(surah: 8, verse: 75)];
      expect(
        SurahBismillahHelper.shouldShowBismillahForNextVerse(
          verses,
          _nextVerse(surah: 9, verse: 1, bismillahPre: false),
        ),
        isFalse,
      );
    });

    test('false when empty verses list', () {
      expect(
        SurahBismillahHelper.shouldShowBismillahForNextVerse(
          const [],
          _nextVerse(surah: 3, verse: 1, bismillahPre: true),
        ),
        isFalse,
      );
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/data/quran_data.dart';

void main() {
  group('getSurahStartPage', () {
    test('returns correct start page for first surah (Al-Fatihah)', () {
      expect(getSurahStartPage(1), 1);
    });

    test('returns correct start page for Al-Baqarah', () {
      expect(getSurahStartPage(2), 2);
    });

    test('returns correct start page for middle surah (e.g. Maryam [19])', () {
      expect(getSurahStartPage(19), 305);
    });

    test('returns correct start page for last surahs', () {
      expect(getSurahStartPage(112), 604);
      expect(getSurahStartPage(113), 604);
      expect(getSurahStartPage(114), 604);
    });

    test('falls back to page 1 for out of bounds surah numbers', () {
      expect(getSurahStartPage(0), 1);
      expect(getSurahStartPage(-5), 1);
      expect(getSurahStartPage(115), 1);
    });
  });
}

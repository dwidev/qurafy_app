import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/models/schedule_verses_model.dart';
import 'package:qurafy_app/features/quran/data/models/verse_model.dart';

void main() {
  group('VerseModel.bismillahPre', () {
    Map<String, dynamic> baseJson({Object? bismillahPre}) => {
      'id': 1,
      'verseNumber': 2,
      'verseKey': '2:2',
      'textUthmani': 'ذَٰلِكَ ٱلْكِتَٰبُ',
      'pageNumber': 2,
      'juzNumber': 1,
      'bismillahPre': ?bismillahPre,
    };

    test('parses bismillahPre = true', () {
      final model = VerseModel.fromJson(baseJson(bismillahPre: true));
      expect(model.bismillahPre, isTrue);
    });

    test('parses bismillahPre = false', () {
      final model = VerseModel.fromJson(baseJson(bismillahPre: false));
      expect(model.bismillahPre, isFalse);
    });

    test('leaves bismillahPre null when key absent', () {
      final model = VerseModel.fromJson(baseJson());
      expect(model.bismillahPre, isNull);
    });

    test('round-trips bismillahPre through toJson', () {
      final model = VerseModel.fromJson(baseJson(bismillahPre: true));
      expect(model.toJson()['bismillahPre'], isTrue);
    });

    test('omits bismillahPre from toJson when null', () {
      final model = VerseModel.fromJson(baseJson());
      expect(model.toJson().containsKey('bismillahPre'), isFalse);
    });
  });

  group('VerseModel.surahName & surahNameArabic (§2.5)', () {
    test('parses surah name fields from API', () {
      final model = VerseModel.fromJson({
        'id': 1,
        'verseNumber': 1,
        'verseKey': '1:1',
        'chapterId': 1,
        'surahName': 'Al-Fatihah',
        'surahNameArabic': 'الفاتحة',
        'textUthmani': 'بِسْمِ',
        'pageNumber': 1,
        'juzNumber': 1,
      });

      expect(model.surahName, 'Al-Fatihah');
      expect(model.surahNameArabic, 'الفاتحة');
      expect(model.toJson()['surahName'], 'Al-Fatihah');
      expect(model.toJson()['surahNameArabic'], 'الفاتحة');
    });

    test('surah name fields null when absent', () {
      final model = VerseModel.fromJson({
        'id': 1,
        'verseNumber': 1,
        'verseKey': '1:1',
        'textUthmani': 'بِسْمِ',
        'pageNumber': 1,
        'juzNumber': 1,
      });

      expect(model.surahName, isNull);
      expect(model.surahNameArabic, isNull);
      expect(model.toJson().containsKey('surahName'), isFalse);
      expect(model.toJson().containsKey('surahNameArabic'), isFalse);
    });
  });

  group('NextVerseModel.bismillahPre & surahNameArabic', () {
    test('parses bismillahPre + surah names from schedule response (§2.5)', () {
      final model = NextVerseModel.fromJson({
        'pageNumber': 22,
        'chapterId': 2,
        'verseNumber': 142,
        'juzNumber': 2,
        'surahName': 'Al-Baqarah',
        'surahNameArabic': 'البقرة',
        'textUthmani': '۞ سَيَقُولُ',
        'bismillahPre': true,
      });
      expect(model.bismillahPre, isTrue);
      expect(model.surahName, 'Al-Baqarah');
      expect(model.surahNameArabic, 'البقرة');
      expect(model.toJson()['bismillahPre'], isTrue);
      expect(model.toJson()['surahNameArabic'], 'البقرة');
    });

    test('bismillahPre null when absent', () {
      final model = NextVerseModel.fromJson({
        'pageNumber': 22,
        'chapterId': 2,
        'verseNumber': 142,
        'juzNumber': 2,
        'surahName': 'Al-Baqarah',
        'textUthmani': '۞ سَيَقُولُ',
      });
      expect(model.bismillahPre, isNull);
      expect(model.surahNameArabic, isNull);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/models/schedule_verses_model.dart';

void main() {
  group('ScheduleVersesModel & NextVerseModel', () {
    const jsonSample = {
      'scheduleId': 's1234567-1234-5678-90ab-cdef12345678',
      'startPosition': {
        'page': 1,
        'surah': 1,
        'verse': 1,
        'juz': 1,
        'surahName': 'Al-Fatihah',
      },
      'endPosition': {
        'page': 8,
        'surah': 2,
        'verse': 56,
        'juz': 1,
        'surahName': 'Al-Baqarah',
      },
      'nextVerse': {
        'pageNumber': 8,
        'chapterId': 2,
        'verseNumber': 57,
        'juzNumber': 1,
        'surahName': 'Al-Baqarah',
        'textUthmani': 'وَظَلَّلْنَا عَلَيْكُمُ ٱلْغَمَامَ...',
        'translations': [
          {'resourceId': 33, 'text': 'Dan Kami menaungi kamu...'},
        ],
      },
      'totalVerses': 63,
      'verses': [
        {
          'id': 1,
          'verseNumber': 1,
          'verseKey': '1:1',
          'textUthmani': 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
          'pageNumber': 1,
          'juzNumber': 1,
          'translation':
              'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
        },
      ],
    };

    test('parses from contract JSON accurately', () {
      final model = ScheduleVersesModel.fromJson(jsonSample);

      expect(model.scheduleId, 's1234567-1234-5678-90ab-cdef12345678');
      expect(model.totalVerses, 63);
      expect(model.verses.length, 1);
      expect(model.verses.first.verseKey, '1:1');

      expect(model.nextVerse, isNotNull);
      expect(model.nextVerse!.surah, 2);
      expect(model.nextVerse!.verse, 57);
      expect(model.nextVerse!.page, 8);
      expect(model.nextVerse!.juz, 1);
      expect(model.nextVerse!.surahName, 'Al-Baqarah');
      expect(
        model.nextVerse!.textUthmani,
        'وَظَلَّلْنَا عَلَيْكُمُ ٱلْغَمَامَ...',
      );
    });

    test('converts to JSON map correctly', () {
      final model = ScheduleVersesModel.fromJson(jsonSample);
      final json = model.toJson();

      expect(json['scheduleId'], 's1234567-1234-5678-90ab-cdef12345678');
      expect(json['totalVerses'], 63);
      expect(json['nextVerse'], isNotNull);
      expect((json['nextVerse'] as Map)['verseNumber'], 57);
    });
  });
}

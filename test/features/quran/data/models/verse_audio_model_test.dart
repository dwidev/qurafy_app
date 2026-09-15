import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/models/reciter_model.dart';
import 'package:qurafy_app/features/quran/data/models/verse_model.dart';

void main() {
  group('VerseModel & VerseAudio parsing', () {
    test('parses verse with translations, transliteration, words and audio segments correctly', () {
      final json = {
        'id': 1,
        'verse_number': 1,
        'verse_key': '1:1',
        'juz_number': 1,
        'page_number': 1,
        'text_uthmani': 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
        'translations': [
          {
            'id': 33,
            'resource_id': 33,
            'text': 'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
          },
          {
            'id': 57,
            'resource_id': 57,
            'text': 'Bismi Allāhi ar-raḥmāni ar-raḥīmi',
          },
        ],
        'audio': {
          'url': 'https://verses.quran.com/Alafasy/mp3/001001.mp3',
          'segments': [
            [1, 0, 480],
            [2, 480, 1100],
            [3, 1100, 2500],
            [4, 2500, 4200],
          ],
        },
        'words': [
          {
            'id': 1,
            'position': 1,
            'text_uthmani': 'بِسْمِ',
            'transliteration': {'text': "bis'mi", 'language_name': 'english'},
            'translation': {
              'text': 'Dengan nama',
              'language_name': 'indonesian',
            },
          },
          {
            'id': 2,
            'position': 2,
            'text_uthmani': 'ٱللَّهِ',
            'transliteration': {'text': 'l-lahi', 'language_name': 'english'},
            'translation': {'text': 'Allah', 'language_name': 'indonesian'},
          },
        ],
      };

      final model = VerseModel.fromJson(json);

      expect(model.id, 1);
      expect(model.verseNumber, 1);
      expect(model.verseKey, '1:1');
      expect(
        model.translationIndo,
        'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
      );
      expect(model.latinTransliteration, 'Bismi Allāhi ar-raḥmāni ar-raḥīmi');
      expect(
        model.fullAudioUrl,
        'https://verses.quran.com/Alafasy/mp3/001001.mp3',
      );
      expect(model.audio?.segments.length, 4);
      expect(model.audio?.segments.first.wordPosition, 1);
      expect(model.audio?.segments.first.startMs, 0);
      expect(model.audio?.segments.first.endMs, 480);
      expect(model.words.length, 2);
      expect(model.words.first.textUthmani, 'بِسْمِ');
    });

    test('parses ReciterModel from json with sampleAudioUrl', () {
      final json = {
        'id': 7,
        'reciterName': 'Mishari Rashid al-`Afasy',
        'style': 'Murattal',
        'translatedName': {
          'name': 'Mishari Rashid al-`Afasy',
          'languageName': 'indonesian',
        },
        'sampleAudioUrl': 'https://verses.quran.com/Alafasy/mp3/001001.mp3',
      };

      final reciter = ReciterModel.fromJson(json);

      expect(reciter.id, 7);
      expect(reciter.reciterName, 'Mishari Rashid al-`Afasy');
      expect(reciter.style, 'Murattal');
      expect(reciter.displayName, 'Mishari Rashid al-`Afasy');
      expect(
        reciter.sampleAudioUrl,
        'https://verses.quran.com/Alafasy/mp3/001001.mp3',
      );
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/models/reciter_model.dart';
import 'package:qurafy_app/features/quran/data/models/verse_model.dart';
import 'package:qurafy_app/core/localization/app_language.dart';

void main() {
  group('VerseModel & VerseAudio parsing', () {
    test('parses verse with translations, transliteration, words and audio segments correctly', () {
      final json = {
        'id': 1,
        'verseNumber': 1,
        'verseKey': '1:1',
        'juzNumber': 1,
        'pageNumber': 1,
        'textUthmani': 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
        'textUthmaniSimple': 'بسم الله الرحمن الرحيم',
        'textUthmaniTajweed': 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
        'textIndopak': 'بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيْمِ',
        'textImlaei': 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
        'textImlaeiSimple': 'بسم الله الرحمن الرحيم',
        'qpcUthmaniHafs': 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
        'transliteration': 'Bismillāhir-raḥmānir-raḥīm',
        'translations': [
          {
            'id': 33,
            'resourceId': 33,
            'language': 'id',
            'name': 'Kemenag RI',
            'text': 'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
          },
          {
            'id': 20,
            'resourceId': 20,
            'language': 'en',
            'name': 'Saheeh International',
            'text': 'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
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
            'position': 1,
            'charTypeName': 'word',
            'textImlaei': 'بِسْمِ',
            'textIndopak': 'بِسۡمِ',
            'translation': {'text': 'Dengan nama'},
          },
          {
            'position': 2,
            'charTypeName': 'word',
            'textImlaei': 'ٱللَّهِ',
            'textIndopak': 'اللهِ',
            'translation': {'text': 'Allah'},
          },
        ],
      };

      final model = VerseModel.fromJson(json);

      expect(model.id, 1);
      expect(model.verseNumber, 1);
      expect(model.verseKey, '1:1');
      expect(model.textUthmani, 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ');
      expect(model.textUthmaniSimple, 'بسم الله الرحمن الرحيم');
      expect(model.textIndopak, 'بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيْمِ');
      expect(model.textImlaei, 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ');
      expect(
        model.translationIndo(AppLanguage.id),
        'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
      );
      expect(model.latinTransliteration, 'Bismillāhir-raḥmānir-raḥīm');
      expect(
        model.fullAudioUrl,
        'https://verses.quran.com/Alafasy/mp3/001001.mp3',
      );
      expect(model.audio?.segments.length, 4);
      expect(model.audio?.segments.first.wordPosition, 1);
      expect(model.audio?.segments.first.startMs, 0);
      expect(model.audio?.segments.first.endMs, 480);
      expect(model.words.length, 2);
      expect(model.words.first.position, 1);
      expect(model.words.first.charTypeName, 'word');
      expect(model.words.first.textUthmani, 'بِسْمِ');
      expect(model.words.first.textIndopak, 'بِسۡمِ');
      expect(model.words.first.translation, 'Dengan nama');
    });

    test('WordItem.textForFont memilih varian sesuai preferensi font', () {
      final json = {
        'id': 4,
        'verseNumber': 4,
        'verseKey': '1:4',
        'juzNumber': 1,
        'pageNumber': 1,
        'textUthmani': 'مَـٰلِكِ يَوْمِ ٱلدِّينِ',
        'textIndopak': 'مٰلِكِ يَوۡمِ الدِّيۡنِؕ‏',
        'words': [
          {
            'position': 1,
            'charTypeName': 'word',
            'textImlaei': 'مَـٰلِكِ',
            'textIndopak': 'مٰلِكِ',
          },
        ],
      };

      final word = VerseModel.fromJson(json).words.first;

      // Preferensi IndoPak → textIndopak.
      expect(word.textForFont('indopak'), 'مٰلِكِ');
      expect(word.textForFont(null), 'مٰلِكِ');

      // Preferensi non-IndoPak → textImlaei (Uthmani).
      expect(word.textForFont('uthmanic'), 'مَـٰلِكِ');
      expect(word.textForFont('amiri'), 'مَـٰلِكِ');
      expect(word.textForFont('scheherazade'), 'مَـٰلِكِ');
    });

    test(
      'WordItem.textForFont fallback ke textUthmani bila textIndopak kosong',
      () {
        final json = {
          'id': 1,
          'verseNumber': 1,
          'verseKey': '1:1',
          'juzNumber': 1,
          'pageNumber': 1,
          'textUthmani': 'بِسْمِ ٱللَّهِ',
          'words': [
            {'position': 1, 'charTypeName': 'word', 'textImlaei': 'بِسْمِ'},
          ],
        };

        final word = VerseModel.fromJson(json).words.first;
        // Tidak ada textIndopak → kembali ke textUthmani.
        expect(word.textForFont('indopak'), 'بِسْمِ');
      },
    );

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
        'hasAyahAudio': false,
        'hasChapterAudio': true,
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
      expect(reciter.hasAyahAudio, isFalse);
      expect(reciter.hasChapterAudio, isTrue);
    });

    test('ReciterModel defaults both audio flags to true when absent', () {
      final reciter = ReciterModel.fromJson({
        'id': 7,
        'reciterName': 'Mishari Rashid al-`Afasy',
      });

      expect(reciter.hasAyahAudio, isTrue);
      expect(reciter.hasChapterAudio, isTrue);
    });
  });
}

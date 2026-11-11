import 'package:flutter_test/flutter_test.dart';

import 'package:qurafy_app/features/quran/data/models/mushaf_page_model.dart';

void main() {
  group('MushafPageModel.fromJson', () {
    test('parses full API response with data wrapper', () {
      final json = <String, dynamic>{
        'code': '200',
        'message': 'success',
        'data': {
          'pageNumber': 3,
          'totalPages': 604,
          'juzNumber': 1,
          'surahsOnPage': [
            {
              'id': 2,
              'nameSimple': 'Al-Baqarah',
              'nameArabic': 'البقرة',
              'nameId': 'Sapi Betina',
              'startVerse': 6,
              'endVerse': 16,
            },
          ],
          'lines': [
            {
              'lineNumber': 1,
              'words': [
                {
                  'wordId': 6905,
                  'text': 'إِنَّ',
                  'textUthmaniTajweed': 'إِ<rule class=ghunnah>نّ</rule>َ',
                  'translation': {'text': 'Indeed', 'textId': 'sesungguhnya'},
                  'verseKey': '2:6',
                  'surahId': 2,
                  'positionInLine': 1,
                  'positionInVerse': 1,
                  'charType': 'word',
                  'pageNumber': 3,
                  'lineNumber': 1,
                },
                {
                  'wordId': 6916,
                  'text': '٦',
                  'verseKey': '2:6',
                  'surahId': 2,
                  'positionInLine': 3,
                  'positionInVerse': 12,
                  'charType': 'end',
                  'ayahNumber': 6,
                  'pageNumber': 3,
                  'lineNumber': 1,
                },
              ],
            },
          ],
        },
      };

      final model = MushafPageModel.fromJson(json);

      expect(model.pageNumber, 3);
      expect(model.totalPages, 604);
      expect(model.juzNumber, 1);
      expect(model.surahsOnPage.length, 1);
      expect(model.surahsOnPage.first.id, 2);
      expect(model.surahsOnPage.first.nameSimple, 'Al-Baqarah');
      expect(model.surahsOnPage.first.nameArabic, 'البقرة');
      expect(model.surahsOnPage.first.nameId, 'Sapi Betina');
      expect(model.surahsOnPage.first.startVerse, 6);
      expect(model.surahsOnPage.first.endVerse, 16);
      expect(model.lines.length, 1);
      expect(model.lines.first.lineNumber, 1);
      expect(model.lines.first.words.length, 2);

      final word = model.lines.first.words.first;
      expect(word.wordId, 6905);
      expect(word.text, 'إِنَّ');
      expect(word.textUthmaniTajweed, 'إِ<rule class=ghunnah>نّ</rule>َ');
      expect(word.translation, 'sesungguhnya');
      expect(word.verseKey, '2:6');
      expect(word.charType, 'word');
      expect(word.isAyahEnd, false);

      final endWord = model.lines.first.words.last;
      expect(endWord.charType, 'end');
      expect(endWord.isAyahEnd, true);
      expect(endWord.ayahNumber, 6);
    });

    test('parses flat JSON without data wrapper', () {
      final json = <String, dynamic>{
        'pageNumber': 1,
        'totalPages': 604,
        'juzNumber': 1,
        'surahsOnPage': <dynamic>[],
        'lines': <dynamic>[],
      };

      final model = MushafPageModel.fromJson(json);

      expect(model.pageNumber, 1);
      expect(model.totalPages, 604);
      expect(model.lines, isEmpty);
      expect(model.surahsOnPage, isEmpty);
    });

    test('falls back to defaults on missing fields', () {
      final model = MushafPageModel.fromJson(<String, dynamic>{});

      expect(model.pageNumber, 0);
      expect(model.totalPages, 604);
      expect(model.juzNumber, 1);
      expect(model.lines, isEmpty);
      expect(model.surahsOnPage, isEmpty);
    });

    test('derives ayahNumber from verseKey when not provided', () {
      final json = <String, dynamic>{
        'pageNumber': 5,
        'totalPages': 604,
        'juzNumber': 1,
        'surahsOnPage': <dynamic>[],
        'lines': [
          {
            'lineNumber': 1,
            'words': [
              {
                'wordId': 100,
                'text': 'Test',
                'verseKey': '3:42',
                'surahId': 3,
                'positionInLine': 1,
                'charType': 'end',
                'pageNumber': 5,
                'lineNumber': 1,
              },
            ],
          },
        ],
      };

      final model = MushafPageModel.fromJson(json);
      final word = model.lines.first.words.first;

      expect(word.ayahNumber, 42);
      expect(word.isAyahEnd, true);
    });
  });
}

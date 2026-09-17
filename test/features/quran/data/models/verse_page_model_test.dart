import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/models/verse_page_model.dart';

void main() {
  test('parses the raw Quran.com verse pagination response', () {
    final model = VersePageModel.fromJson({
      'data': [
        {
          'id': 1,
          'verseNumber': 1,
          'verseKey': '1:1',
          'textUthmani': 'بِسْمِ اللَّهِ',
          'translations': [
            {'resourceId': 33, 'text': 'Dengan nama Allah.'},
          ],
          'pageNumber': 1,
          'juzNumber': 1,
        },
      ],
      'pagination': {
        'page': 1,
        'limit': 20,
        'totalItems': 7,
        'totalPages': 2,
        'hasNextPage': true,
      },
    });

    expect(model.currentPage, 1);
    expect(model.totalPages, 2);
    expect(model.hasNextPage, isTrue);
    expect(model.verses.single.verseKey, '1:1');
  });
}

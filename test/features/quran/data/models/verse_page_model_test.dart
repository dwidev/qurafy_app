import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/models/verse_page_model.dart';

void main() {
  test('parses the raw Quran.com verse pagination response', () {
    final model = VersePageModel.fromJson({
      'verses': [
        {
          'id': 1,
          'verse_number': 1,
          'verse_key': '1:1',
          'text_uthmani': 'بِسْمِ اللَّهِ',
          'translations': [
            {'text': 'Dengan nama Allah.'},
          ],
          'page_number': 1,
          'juz_number': 1,
        },
      ],
      'pagination': {'current_page': 1, 'total_pages': 2},
    });

    expect(model.currentPage, 1);
    expect(model.totalPages, 2);
    expect(model.hasNextPage, isTrue);
    expect(model.verses.single.verseKey, '1:1');
  });
}

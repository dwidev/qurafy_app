import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/models/verse_model.dart';

void main() {
  group('WordItemModel - Indonesian Translation Support', () {
    test('memilih textId (Indonesia) jika tersedia', () {
      final json = {
        'position': 1,
        'charTypeName': 'word',
        'textImlaei': 'بِسْمِ',
        'textIndopak': 'بِسۡمِ',
        'translation': {'text': 'In (the) name', 'textId': 'dengan nama'},
      };

      final word = WordItemModel.fromJson(json);

      expect(word.position, 1);
      expect(word.translation, 'dengan nama');
      expect(word.translationEn, 'In (the) name');
    });

    test('jatuh ke text (Inggris) bila textId kosong', () {
      final json = {
        'position': 2,
        'charTypeName': 'word',
        'textImlaei': 'اللَّهِ',
        'textIndopak': 'اللهِ',
        'translation': {'text': '(of) Allah', 'textId': ''},
      };

      final word = WordItemModel.fromJson(json);

      expect(word.translation, '(of) Allah');
    });

    test('mendukung deserialisasi jika translation berupa string langsung', () {
      final json = {
        'position': 3,
        'charTypeName': 'word',
        'textImlaei': 'الرَّحْمَٰنِ',
        'translation': 'Yang Maha Pengasih',
      };

      final word = WordItemModel.fromJson(json);

      expect(word.translation, 'Yang Maha Pengasih');
    });
  });
}

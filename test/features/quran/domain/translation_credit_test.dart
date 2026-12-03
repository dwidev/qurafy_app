import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';

Verse _verse(List<TranslationItem> translations) {
  return Verse(
    id: 1,
    verseNumber: 1,
    verseKey: '1:1',
    textUthmani: 'بِسْمِ اللَّهِ',
    pageNumber: 1,
    juzNumber: 1,
    translations: translations,
  );
}

void main() {
  group('kredit terjemahan', () {
    test('mengambil atribusi resource yang benar-benar dipilih', () {
      final verse = _verse([
        const TranslationItem(resourceId: 57, text: 'transliterasi'),
        const TranslationItem(
          resourceId: 33,
          language: 'id',
          name: 'Kemenag',
          author: 'Kementerian Agama RI',
          attribution: 'Terjemahan Kemenag, digunakan dengan izin.',
          text: 'Dengan nama Allah',
        ),
      ]);

      expect(verse.translationIndo, 'Dengan nama Allah');
      expect(
        verse.translationCredit,
        'Terjemahan Kemenag, digunakan dengan izin.',
      );
    });

    test('atribusi kosong jatuh ke penulis, lalu nama resource', () {
      final authorOnly = _verse([
        const TranslationItem(
          resourceId: 33,
          author: 'Kementerian Agama RI',
          attribution: '   ',
          text: 'Dengan nama Allah',
        ),
      ]);
      expect(authorOnly.translationCredit, 'Kementerian Agama RI');

      final nameOnly = _verse([
        const TranslationItem(
          resourceId: 33,
          name: 'Kemenag',
          text: 'Dengan nama Allah',
        ),
      ]);
      expect(nameOnly.translationCredit, 'Kemenag');
    });

    test('tanpa terjemahan tidak menampilkan apa pun', () {
      expect(_verse(const []).translationCredit, '');
    });

    test('halaman mushaf memakai kredit ayat pertamanya', () {
      final page = MushafPage(
        pageNumber: 1,
        totalPages: 604,
        juzNumber: 1,
        surahsOnPage: const [],
        lines: const [],
        verses: const [
          MushafPageVerse(
            verseKey: '1:1',
            translations: [
              TranslationItem(
                resourceId: 33,
                attribution: 'Kemenag',
                text: 'Dengan nama Allah',
              ),
            ],
          ),
        ],
      );

      expect(page.translationCredit, 'Kemenag');
    });
  });
}

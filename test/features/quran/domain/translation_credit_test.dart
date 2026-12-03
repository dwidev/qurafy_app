import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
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

const _kemenag = TranslationItem(
  resourceId: 33,
  language: 'id',
  name: 'Kemenag',
  attribution: 'Terjemahan Kemenag, digunakan dengan izin.',
  text: 'Dengan nama Allah',
);

const _saheeh = TranslationItem(
  resourceId: 20,
  language: 'en',
  name: 'Saheeh International',
  attribution: 'Saheeh International, used with permission.',
  text: 'In the name of Allah',
);

const _latin = TranslationItem(
  resourceId: 57,
  text: 'Bismillāhir-raḥmānir-raḥīm',
);

void main() {
  group('pemilihan terjemahan per bahasa', () {
    test('id memilih resource 33, en memilih resource 20', () {
      final verse = _verse([_latin, _saheeh, _kemenag]);

      expect(verse.displayedTranslation(AppLanguage.id)?.resourceId, 33);
      expect(verse.displayedTranslation(AppLanguage.en)?.resourceId, 20);
      expect(verse.translationIndo(AppLanguage.en), 'In the name of Allah');
    });

    test('resource bahasa hilang jatuh ke resource non-transliterasi', () {
      final verse = _verse([
        _latin,
        const TranslationItem(resourceId: 131, text: 'Other language'),
      ]);

      expect(verse.displayedTranslation(AppLanguage.en)?.resourceId, 131);
      expect(verse.translationIndo(AppLanguage.en), 'Other language');
    });

    test('entri bertext kosong dilewati', () {
      final verse = _verse([
        const TranslationItem(resourceId: 33, language: 'id', text: ''),
        _saheeh,
      ]);

      expect(verse.displayedTranslation(AppLanguage.id)?.resourceId, 20);
    });

    test('hanya transliterasi tidak pernah dipakai sebagai terjemahan', () {
      final verse = _verse([_latin]);

      expect(verse.displayedTranslation(AppLanguage.id), isNull);
      expect(verse.displayedTranslation(AppLanguage.en), isNull);
      expect(verse.translationIndo(AppLanguage.id), '');
    });
  });

  group('kredit terjemahan', () {
    test('mengikuti entri yang dipilih, bukan selalu resource 33', () {
      final verse = _verse([_latin, _saheeh, _kemenag]);

      expect(verse.translationCredit(AppLanguage.id), contains('Kemenag'));
      expect(verse.translationCredit(AppLanguage.en), contains('Saheeh'));
    });

    test('atribusi kosong jatuh ke penulis, lalu nama resource', () {
      final authorOnly = _verse([
        const TranslationItem(
          resourceId: 20,
          author: 'Saheeh International',
          attribution: '   ',
          text: 'In the name of Allah',
        ),
      ]);
      expect(
        authorOnly.translationCredit(AppLanguage.en),
        'Saheeh International',
      );

      final nameOnly = _verse([
        const TranslationItem(
          resourceId: 20,
          name: 'Saheeh',
          text: 'In the name of Allah',
        ),
      ]);
      expect(nameOnly.translationCredit(AppLanguage.en), 'Saheeh');
    });

    test('halaman mushaf memakai pemilihan yang sama', () {
      final page = MushafPage(
        pageNumber: 1,
        totalPages: 604,
        juzNumber: 1,
        surahsOnPage: const [],
        lines: const [],
        verses: const [
          MushafPageVerse(verseKey: '1:1', translations: [_kemenag, _saheeh]),
        ],
      );

      expect(page.translationCredit(AppLanguage.id), contains('Kemenag'));
      expect(page.translationCredit(AppLanguage.en), contains('Saheeh'));
      expect(
        page.ayahTranslation(1, 1, AppLanguage.en),
        'In the name of Allah',
      );
    });
  });
}

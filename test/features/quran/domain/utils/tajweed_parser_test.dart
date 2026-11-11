import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/domain/utils/tajweed_parser.dart';

void main() {
  group('TajweedParser — pemetaan kelas', () {
    const cases = {
      'ham_wasl': TajweedRule.silent,
      'slnt': TajweedRule.silent,
      'laam_shamsiyah': TajweedRule.silent,
      'madda_normal': TajweedRule.madd,
      'madda_permissible': TajweedRule.madd,
      'madda_necessary': TajweedRule.maddLazim,
      'madda_obligatory': TajweedRule.maddWajib,
      'madda_obligatory_mottasel': TajweedRule.maddWajib,
      'madda_obligatory_monfasel': TajweedRule.madd,
      'ghunnah': TajweedRule.ghunnah,
      'qalaqah': TajweedRule.qalqalah,
      'ikhafa': TajweedRule.ikhfa,
      'ikhafa_shafawi': TajweedRule.ikhfa,
      'iqlab': TajweedRule.iqlab,
      'idgham_ghunnah': TajweedRule.idghamBighunnah,
      'idgham_wo_ghunnah': TajweedRule.idghamBilaghunnah,
      'idgham_shafawi': TajweedRule.idghamBighunnah,
      'idgham_mutajanisayn': TajweedRule.idghamBilaghunnah,
      'idgham_mutaqaribayn': TajweedRule.idghamBilaghunnah,
    };

    cases.forEach((className, expected) {
      test(className, () {
        final tokens = TajweedParser.parse('<rule class=$className>ن</rule>');
        expect(tokens, hasLength(1));
        expect(tokens.single.rule, expected);
      });
    });
  });

  test('teks tanpa tag menjadi satu token tanpa aturan', () {
    final tokens = TajweedParser.parse('بِسْمِ اللَّهِ');

    expect(tokens, hasLength(1));
    expect(tokens.single.text, 'بِسْمِ اللَّهِ');
    expect(tokens.single.rule, isNull);
  });

  test('wordTokens membuang markup dan menjaga urutan kata', () {
    final words = TajweedParser.wordTokens(
      'بِسْمِ <rule class=ham_wasl>ٱ</rule>للَّهِ <rule class=laam_shamsiyah>ل</rule>رَّحۡمَ<rule class=madda_normal>ـٰ</rule>نِ',
    );

    expect(words, hasLength(3));
    expect(words[0].map((t) => t.text).join(), 'بِسْمِ');
    expect(words[1].map((t) => t.text).join(), 'ٱللَّهِ');
    expect(words[2].map((t) => t.text).join(), 'لرَّحۡمَـٰنِ');
  });

  test('teks di luar tag dipertahankan berurutan', () {
    final tokens = TajweedParser.parse(
      'بِسْمِ <rule class=ham_wasl>ٱ</rule>للَّهِ',
    );

    expect(tokens.map((t) => t.text).toList(), ['بِسْمِ ', 'ٱ', 'للَّهِ']);
    expect(tokens[1].rule, TajweedRule.silent);
  });

  test('kelas tak dikenal dirender sebagai teks biasa', () {
    final tokens = TajweedParser.parse('<rule class=kelas_baru>ن</rule>');

    expect(tokens.single.rule, isNull);
  });

  test('class dengan tanda kutip tetap ter-parse', () {
    final tokens = TajweedParser.parse('<rule class="ghunnah">ن</rule>');

    expect(tokens.single.rule, TajweedRule.ghunnah);
  });

  test('tag <tajweed> diterima sebagai toleransi', () {
    final tokens = TajweedParser.parse(
      '<tajweed class=madda_normal>ٱ</tajweed>',
    );

    expect(tokens.single.rule, TajweedRule.madd);
  });

  test('custom-alef-maksora bersarang di dalam madda_normal di-flatten', () {
    final tokens = TajweedParser.parse(
      'و<rule class=madda_normal>'
      '<rule class=custom-alef-maksora>ٰ</rule>'
      '</rule>حِدَ',
    );

    expect(tokens.map((t) => t.rule).toList(), [null, TajweedRule.madd, null]);
    expect(tokens[1].text, '\u0670');
  });

  test('entitas HTML di-decode', () {
    final tokens = TajweedParser.parse('ٱفۡتَرَ&gt;ٮٰهُ');

    expect(tokens.single.text, contains('>'));
    expect(tokens.single.text, isNot(contains('&gt;')));
  });

  test('markup tidak tertutup melempar TajweedParseException', () {
    expect(
      () => TajweedParser.parse('<rule class=ghunnah>ن'),
      throwsA(isA<TajweedParseException>()),
    );
  });

  test('markup bertumpuk melempar TajweedParseException', () {
    expect(
      () => TajweedParser.parse(
        '<rule class=ghunnah>ن<rule class=madda_normal>ا</rule></rule>',
      ),
      throwsA(isA<TajweedParseException>()),
    );
  });
}

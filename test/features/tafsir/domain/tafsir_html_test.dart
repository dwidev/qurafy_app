import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/tafsir/domain/utils/tafsir_html.dart';

void main() {
  group('parseTafsirHtml', () {
    test('memisahkan heading dan paragraf, menandai tebal dan miring', () {
      final blocks = parseTafsirHtml(
        '<h2>Basmalah</h2><p>Memulai dengan <b>nama Allah</b> dan '
        '<i>rahmat</i>-Nya.</p>',
      );

      expect(blocks, hasLength(2));
      expect(blocks[0].kind, TafsirBlockKind.heading);
      expect(blocks[0].headingLevel, 2);
      expect(blocks[0].spans.single.text, 'Basmalah');

      expect(blocks[1].kind, TafsirBlockKind.paragraph);
      expect(
        blocks[1].spans.map((span) => span.text).join(),
        'Memulai dengan nama Allah dan rahmat-Nya.',
      );
      expect(
        blocks[1].spans.where((span) => span.isBold).single.text,
        'nama Allah',
      );
      expect(
        blocks[1].spans.where((span) => span.isItalic).single.text,
        'rahmat',
      );
    });

    test('setiap <li> jadi butir sendiri', () {
      final blocks = parseTafsirHtml('<ul><li>Satu</li><li>Dua</li></ul>');

      expect(
        blocks.map((block) => block.kind),
        everyElement(TafsirBlockKind.listItem),
      );
      expect(blocks, hasLength(2));
      expect(blocks[0].spans.single.text, 'Satu');
      expect(blocks[1].spans.single.text, 'Dua');
    });

    test('br jadi baris baru dan entity di-decode', () {
      final blocks = parseTafsirHtml('A &amp; B<br>C &lt; D&nbsp;E');

      expect(blocks, hasLength(1));
      expect(blocks.single.spans.single.text, 'A & B\nC < D E');
    });

    test('teks biasa tanpa markup tetap satu paragraf', () {
      final blocks = parseTafsirHtml('Tafsir Kemenag tanpa markup.');

      expect(blocks, hasLength(1));
      expect(blocks.single.kind, TafsirBlockKind.paragraph);
      expect(blocks.single.spans.single.text, 'Tafsir Kemenag tanpa markup.');
    });

    test('tag tak dikenal dibuang, atributnya tidak ikut tampil', () {
      final blocks = parseTafsirHtml(
        '<p class="x">Isi <span style="color:red">penting</span></p>',
      );

      expect(blocks.single.spans.single.text, 'Isi penting');
    });

    test('teks kosong menghasilkan daftar kosong', () {
      expect(parseTafsirHtml(''), isEmpty);
      expect(parseTafsirHtml('   '), isEmpty);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/mushaf_line_row.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/mushaf_madinah_page.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/mushaf_ornaments.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';

const _page = MushafPage(
  pageNumber: 3,
  totalPages: 604,
  juzNumber: 1,
  surahsOnPage: [
    SurahOnPage(
      id: 2,
      nameSimple: 'Al-Baqarah',
      nameArabic: 'البقرة',
      nameId: 'Sapi Betina',
      startVerse: 6,
      endVerse: 16,
    ),
  ],
  lines: [
    MushafLine(
      lineNumber: 1,
      words: [
        MushafWord(
          wordId: 1,
          text: 'إِنَّ',
          verseKey: '2:10',
          surahId: 2,
          ayahNumber: 10,
          positionInLine: 1,
          charType: 'word',
          pageNumber: 3,
          lineNumber: 1,
        ),
        MushafWord(
          wordId: 2,
          text: '١٠',
          verseKey: '2:10',
          surahId: 2,
          ayahNumber: 10,
          positionInLine: 2,
          charType: 'end',
          pageNumber: 3,
          lineNumber: 1,
        ),
      ],
    ),
  ],
);

void main() {
  testWidgets('skala baris memperbesar teks dan badge', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Scaffold(
          body: SizedBox(
            width: 600,
            child: MushafJustifiedLineRow(line: _page.lines.first, scale: 2.0),
          ),
        ),
      ),
    );

    final word = tester.widget<Text>(find.text('إِنَّ'));
    expect(word.style?.fontSize, 42.0);
  });

  testWidgets('halaman mushaf menyempit mengikuti rasio di layar lebar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: const Scaffold(body: MushafMadinahPage(pageData: _page)),
      ),
    );

    final pageFinder = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.foregroundPainter is MushafPageFramePainter,
    );
    final size = tester.getSize(pageFinder);

    expect(size.width, lessThan(1000));
    expect(size.width / size.height, closeTo(0.66, 0.01));
  });
}

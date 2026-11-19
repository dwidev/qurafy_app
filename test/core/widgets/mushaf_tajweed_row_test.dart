import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/mushaf_line_row.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';

const _line = MushafLine(
  lineNumber: 1,
  words: [
    MushafWord(
      wordId: 1,
      text: 'إِنَّ',
      textUthmaniTajweed: 'إِ<rule class=ghunnah>نّ</rule>َ',
      verseKey: '2:10',
      surahId: 2,
      ayahNumber: 10,
      positionInLine: 1,
      charType: 'word',
      pageNumber: 3,
      lineNumber: 1,
    ),
  ],
);

Widget _wrap({required bool showTajweed, bool hideText = false}) {
  return MaterialApp(
    theme: QurafyTheme.light,
    home: Scaffold(
      body: SizedBox(
        width: 600,
        child: MushafJustifiedLineRow(
          line: _line,
          showTajweed: showTajweed,
          hideText: hideText,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('showTajweed mewarnai kata dan menyembunyikan markup', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(showTajweed: true));

    expect(find.textContaining('<rule'), findsNothing);

    final colors = <Color?>[];
    for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
      rich.text.visitChildren((span) {
        if (span is TextSpan) colors.add(span.style?.color);
        return true;
      });
    }
    expect(colors, contains(TajweedColors.light.pink));
  });

  testWidgets('showTajweed mati merender teks biasa', (tester) async {
    await tester.pumpWidget(_wrap(showTajweed: false));

    expect(find.text('إِنَّ'), findsOneWidget);
  });

  testWidgets('hideText mengganti kata dengan titik', (tester) async {
    await tester.pumpWidget(_wrap(showTajweed: false, hideText: true));

    expect(find.text('إِنَّ'), findsNothing);
  });
}

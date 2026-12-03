import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/mushaf_line_row.dart';
import 'package:qurafy_app/core/widgets/reader/qf_word_tooltip.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';

const _line = MushafLine(
  lineNumber: 1,
  words: [
    MushafWord(
      wordId: 1,
      text: 'إِنَّ',
      translation: 'sesungguhnya',
      verseKey: '2:10',
      surahId: 2,
      ayahNumber: 10,
      positionInLine: 1,
      positionInVerse: 1,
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
);

Widget _wrap({required void Function(int, int) onAyahTap}) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(
      body: SizedBox(
        width: 600,
        child: MushafJustifiedLineRow(line: _line, onAyahTap: onAyahTap),
      ),
    ),
  );
}

void main() {
  testWidgets('tap kata membuka tooltip, tap nomor ayat membuka lembar ayat', (
    tester,
  ) async {
    var ayahTaps = 0;
    await tester.pumpWidget(
      _wrap(onAyahTap: (surahId, ayahNumber) => ayahTaps++),
    );

    await tester.tap(find.text('إِنَّ'));
    await tester.pumpAndSettle();
    expect(find.byType(QfWordTooltip), findsOneWidget);
    expect(find.text('sesungguhnya'), findsOneWidget);
    expect(ayahTaps, 0);

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byType(QfWordTooltip), findsNothing);

    await tester.tap(find.byType(ModernAyahBadge));
    await tester.pump();
    expect(ayahTaps, 1);
  });
}

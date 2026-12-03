import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preview_card.dart';

Widget _wrap(UserSettings settings) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(
      body: ReaderPreviewCard(settings: settings, reciterName: 'Alafasy'),
    ),
  );
}

String _arabicPlainText(WidgetTester tester, String contains) {
  final rich = tester
      .widgetList<RichText>(find.byType(RichText))
      .firstWhere((widget) => widget.text.toPlainText().contains(contains));
  return rich.text.toPlainText();
}

void main() {
  testWidgets('pratinjau mushaf: tajwid hanya mewarnai, teks tidak berubah', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const UserSettings(readerMode: 'mushaf', showTajweed: false)),
    );
    final plain = _arabicPlainText(tester, 'رَيْبَ');

    await tester.pumpWidget(
      _wrap(const UserSettings(readerMode: 'mushaf', showTajweed: true)),
    );
    final colored = _arabicPlainText(tester, 'رَيْبَ');

    expect(colored, plain);
    expect(find.textContaining('<'), findsNothing);

    final colors = <Color?>[];
    tester
        .widgetList<RichText>(find.byType(RichText))
        .firstWhere((widget) => widget.text.toPlainText().contains('رَيْبَ'))
        .text
        .visitChildren((span) {
          if (span is TextSpan) colors.add(span.style?.color);
          return true;
        });
    expect(colors, contains(TajweedColors.light.green));
  });

  testWidgets('pratinjau ayat: tajwid hanya mewarnai, teks tidak berubah', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const UserSettings(readerMode: 'verse', showTajweed: false)),
    );
    final plain = _arabicPlainText(tester, 'للَّهِ');

    await tester.pumpWidget(
      _wrap(const UserSettings(readerMode: 'verse', showTajweed: true)),
    );
    final colored = _arabicPlainText(tester, 'للَّهِ');

    expect(colored, plain);
    expect(find.textContaining('<'), findsNothing);
  });

  testWidgets('menampilkan tipe/gaya qari jika tersedia', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: const Scaffold(
          body: ReaderPreviewCard(
            settings: UserSettings(readerMode: 'verse'),
            reciterName: 'Mohamed Siddiq al-Minshawi',
            reciterStyle: 'Mujawwad',
            reciterId: 8,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Mohamed Siddiq al-Minshawi (Mujawwad)'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/arabic_font_selector.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('id'),

  supportedLocales: AppLocalizations.supportedLocales,

  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: QurafyTheme.light,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('font nonaktif tidak memicu pemilihan', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _wrap(
        ArabicFontSelector(
          currentFontKey: 'uthmanic',
          disabledFontKeys: const {'indopak'},
          onFontSelected: (key) => picked = key,
        ),
      ),
    );

    expect(find.text('IndoPak'), findsNothing);
    expect(picked, isNull);

    await tester.tap(find.text('Amiri'));
    expect(picked, 'amiri');
  });
}

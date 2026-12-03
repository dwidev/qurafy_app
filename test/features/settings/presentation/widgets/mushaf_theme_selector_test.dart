import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/mushaf_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/mushaf_theme_selector.dart';

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('id'),

  supportedLocales: AppLocalizations.supportedLocales,

  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: QurafyTheme.light,
  home: Scaffold(
    body: SizedBox(width: 360, child: SingleChildScrollView(child: child)),
  ),
);

void main() {
  testWidgets('menampilkan semua tema dan memilih yang diketuk', (
    tester,
  ) async {
    String? picked;

    await tester.pumpWidget(
      _wrap(
        MushafThemeSelector(
          selectedId: 'krem',
          isPro: true,
          onSelected: (id) => picked = id,
        ),
      ),
    );

    for (final theme in mushafThemes) {
      final expectedLabel = theme.id == 'classic' ? 'Klasik' : theme.label;
      expect(find.text(expectedLabel), findsOneWidget);
    }
    expect(find.text('PRO'), findsNothing);

    await tester.ensureVisible(find.text('Zamrud'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zamrud'));
    expect(picked, 'zamrud');
  });

  testWidgets('tema Pro terkunci untuk pengguna gratis', (tester) async {
    String? picked;
    var paywallOpened = false;

    await tester.pumpWidget(
      _wrap(
        MushafThemeSelector(
          selectedId: 'krem',
          onSelected: (id) => picked = id,
          onLockedTap: () => paywallOpened = true,
        ),
      ),
    );

    expect(find.text('PRO'), findsNWidgets(6));

    await tester.ensureVisible(find.text('Marun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marun'));

    expect(picked, isNull);
    expect(paywallOpened, isTrue);

    await tester.ensureVisible(find.text('Krem'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Krem'));
    expect(picked, isNull);

    await tester.ensureVisible(find.text('Zaitun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zaitun'));
    expect(picked, 'zaitun');
  });

  test('id tema tak dikenal jatuh ke tema bawaan', () {
    expect(mushafThemeById('tidak-ada'), mushafClassicTheme);
    expect(mushafThemeById('krem').id, 'krem');
    expect(isProMushafTheme('zamrud'), isTrue);
    expect(isProMushafTheme('classic'), isFalse);
  });
}

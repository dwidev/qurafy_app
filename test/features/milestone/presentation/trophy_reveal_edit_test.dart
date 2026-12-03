import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';

const _trophy = MilestoneTrophy(
  target: 1,
  tier: TrophyTier.common,
  label: '1',
  title: '1 juz',
);

Future<void> _openCard(WidgetTester tester, {bool share = true}) async {
  tester.view.physicalSize = const Size(800.0, 1200.0);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,

      theme: QurafyTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showTrophyReveal(
                context,
                trophy: _trophy,
                achieved: true,
                caption: 'Selesai',
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  if (!share) return;
  await tester.tap(find.widgetWithText(InkWell, 'Bagikan'));
  await tester.pumpAndSettle();
}

Future<void> _enterEdit(WidgetTester tester) async {
  await tester.tap(find.text('Edit'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mode edit: slider menggantikan tombol bulat, swipe ala page', (
    tester,
  ) async {
    await _openCard(tester);
    await _enterEdit(tester);

    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('Salin Teks'), findsNothing);
    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('Opasitas foto · Ka\'bah'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-320.0, 0.0));
    await tester.pumpAndSettle();

    expect(find.text('Opasitas foto · Makkah'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Selesai'));
    await tester.pumpAndSettle();

    expect(find.byType(Slider), findsNothing);
    expect(find.text('Edit'), findsOneWidget);
  });

  testWidgets('kembali ke tampilan awal melepas background', (tester) async {
    await _openCard(tester);
    await _enterEdit(tester);

    expect(find.byType(PageView), findsOneWidget);

    await tester.tap(find.text('Kembali'));
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsNothing);
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('ketuk di luar kartu menutup overlay', (tester) async {
    await _openCard(tester, share: false);
    expect(find.text('1 juz'), findsOneWidget);

    await tester.tapAt(const Offset(400.0, 40.0));
    await tester.pumpAndSettle();

    expect(find.text('1 juz'), findsNothing);
    expect(find.text('buka'), findsOneWidget);
  });

  testWidgets('mode bagikan tidak tertutup oleh ketukan', (tester) async {
    await _openCard(tester);
    expect(find.text('1 juz'), findsOneWidget);

    await tester.tapAt(const Offset(400.0, 40.0));
    await tester.pumpAndSettle();

    expect(find.text('1 juz'), findsOneWidget);
  });
}

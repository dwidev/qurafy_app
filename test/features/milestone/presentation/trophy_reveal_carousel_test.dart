import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';

void main() {
  testWidgets('dua lencana tampil bersebelahan dan bisa diganti dengan tap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800.0, 1200.0);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showTrophyCarousel(
                  context,
                  trophies: [
                    milestoneTrophyByCode('juz_5')!,
                    milestoneTrophyByCode('streak_10')!,
                  ],
                  achieved: true,
                  caption: 'Tercapai',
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

    expect(find.text('5 juz'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('milestone-badge-streak_10')));
    await tester.pumpAndSettle();

    expect(find.text('Streak 10 hari'), findsWidgets);
  });
  testWidgets('carousel tetap terlihat sampai ditutup, tanpa auto-close', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800.0, 1200.0);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showTrophyCarousel(
                  context,
                  trophies: [milestoneTrophyByCode('supporter_qurafy')!],
                  achieved: true,
                  caption: 'Pendukung Qurafy',
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final badge = find.text('Pendukung Qurafy');
    expect(badge, findsWidgets);

    // Tidak ada timer auto-close: 10 detik berlalu, overlay tetap ada.
    await tester.pump(const Duration(seconds: 10));
    expect(badge, findsWidgets);

    // Baru tertutup setelah pengguna menyentuh overlay.
    await tester.tapAt(const Offset(4.0, 4.0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(badge, findsNothing);
  });
}

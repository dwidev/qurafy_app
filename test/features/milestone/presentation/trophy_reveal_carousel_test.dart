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

    expect(find.text('10 hari streak'), findsWidgets);
  });
}

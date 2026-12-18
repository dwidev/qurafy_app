import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Membungkus widget dengan [MaterialApp] ber-tema dan lokal Indonesia untuk
/// pengujian lencana Pro bersama.
Widget _wrapWithTheme(ThemeData theme, Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: const Locale('id'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: theme,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('QfProMedalBadge', () {
    testWidgets(
      'mendelegasikan ke TrophyBadge sovereign first_pro_member dengan semantics coreProMedalSemantics',
      (tester) async {
        final pro = milestoneTrophyByCode('first_pro_member')!;
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            _wrapWithTheme(
              QurafyTheme.light,
              const QfProMedalBadge(size: 54.0),
            ),
          );
          await tester.pump();

          final trophyFinder = find.descendant(
            of: find.byType(QfProMedalBadge),
            matching: find.byType(TrophyBadge),
          );
          expect(trophyFinder, findsOneWidget);

          final trophy = tester.widget<TrophyBadge>(trophyFinder);
          expect(trophy.target, pro.target);
          expect(trophy.tier, TrophyTier.legendary);
          expect(trophy.achieved, isTrue);
          expect(trophy.shape, TrophyShape.sovereign);
          expect(trophy.icon, LucideIcons.crown);
          expect(trophy.customLabel, pro.customLabel);
          expect(trophy.imageAsset, pro.imageAsset);
          expect(trophy.crownCount, pro.crownCount);
          expect(trophy.juzLevel, pro.juzLevel);
          expect(trophy.activityLevel, pro.activityLevel);
          expect(trophy.streakLevel, pro.streakLevel);
          expect(trophy.size, 54.0);

          final l10n = AppLocalizations.of(
            tester.element(find.byType(QfProMedalBadge)),
          );
          expect(
            find.bySemanticsLabel(l10n.coreProMedalSemantics),
            findsOneWidget,
          );
          expect(find.byIcon(LucideIcons.crown), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'merender 16px, 30px, 54px, dan bawaan 20px pada terang/gelap tanpa galat atau overflow',
      (tester) async {
        final flutterErrors = <FlutterErrorDetails>[];
        final previousOnError = FlutterError.onError;
        FlutterError.onError = flutterErrors.add;
        addTearDown(() {
          FlutterError.onError = previousOnError;
        });

        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final size in const [16.0, 20.0, 30.0, 54.0]) {
            await tester.pumpWidget(
              _wrapWithTheme(theme, QfProMedalBadge(size: size)),
            );
            await tester.pump();

            final medalFinder = find.byType(QfProMedalBadge);
            expect(medalFinder, findsOneWidget);
            expect(
              find.descendant(
                of: medalFinder,
                matching: find.byType(TrophyBadge),
              ),
              findsOneWidget,
            );
            expect(find.byIcon(LucideIcons.crown), findsOneWidget);

            final renderSize = tester.getSize(medalFinder);
            expect(renderSize.width, closeTo(size, 0.01));
            expect(renderSize.height, closeTo(size * 60.0 / 52.0, 0.01));
            expect(tester.takeException(), isNull);
          }
        }

        expect(flutterErrors, isEmpty);
      },
    );
  });

  group('QfProBadge & QfQurafyProWordmark', () {
    testWidgets('tetap menampilkan pill PRO dan wordmark Qurafy PRO', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(QurafyTheme.light, const QfQurafyProWordmark()),
      );
      await tester.pump();

      expect(find.text('Qurafy'), findsOneWidget);
      expect(find.byType(QfProBadge), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
      expect(find.byType(TrophyBadge), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

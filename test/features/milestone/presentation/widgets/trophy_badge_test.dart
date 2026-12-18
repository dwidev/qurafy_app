import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';

/// Membungkus daftar lencana dengan tema tertentu untuk pengujian render.
Widget _wrapWithTheme(ThemeData theme, Widget child) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('TrophyBadge ketupat variants', () {
    testWidgets(
      'merender kedua varian ketupat di tema terang dan gelap tanpa teks tahun Masehi',
      (tester) async {
        final khatamRamadan = milestoneTrophyByCode('ramadan_khatam_2027')!;
        final ramadan = milestoneTrophyByCode('ramadan_presence_2027')!;

        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            await tester.pumpWidget(
              _wrapWithTheme(
                theme,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final size in const [48.0, 64.0, 168.0]) ...[
                      TrophyBadge(
                        target: khatamRamadan.target,
                        tier: khatamRamadan.tier,
                        achieved: achieved,
                        shape: khatamRamadan.shape,
                        icon: khatamRamadan.icon,
                        size: size,
                      ),
                      TrophyBadge(
                        target: ramadan.target,
                        tier: ramadan.tier,
                        achieved: achieved,
                        shape: ramadan.shape,
                        icon: ramadan.icon,
                        size: size,
                      ),
                    ],
                  ],
                ),
              ),
            );
            await tester.pump();

            expect(find.byType(TrophyBadge), findsNWidgets(6));
            expect(find.text('2027'), findsNothing);
            expect(find.byType(Icon), findsNothing);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets('tetap merender bentuk lencana lain dengan normal', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          QurafyTheme.light,
          const Wrap(
            children: [
              TrophyBadge(
                target: 1,
                tier: TrophyTier.common,
                achieved: true,
                shape: TrophyShape.shield,
              ),
              TrophyBadge(
                target: 30,
                tier: TrophyTier.legendary,
                achieved: true,
                shape: TrophyShape.crown,
              ),
              TrophyBadge(
                target: 600,
                tier: TrophyTier.legendary,
                achieved: true,
                shape: TrophyShape.dome,
              ),
              TrophyBadge(
                target: 1,
                tier: TrophyTier.legendary,
                achieved: false,
                shape: TrophyShape.sovereign,
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('30'), findsOneWidget);
      expect(find.text('600'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

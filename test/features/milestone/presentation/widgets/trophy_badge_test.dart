import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/milestone_l10n.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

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
      final trophies = [
        milestoneTrophyByCode('juz_1')!,
        milestoneTrophyByCode('juz_10')!,
        milestoneTrophyByCode('juz_20')!,
        milestoneTrophyByCode('juz_25')!,
        milestoneTrophyByCode('juz_30')!,
        milestoneTrophyByCode('activity_600')!,
        milestoneTrophyByCode('activity_700')!,
        milestoneTrophyByCode('activity_800')!,
        milestoneTrophyByCode('activity_900')!,
        milestoneTrophyByCode('activity_1000')!,
        milestoneTrophyByCode('streak_75')!,
        milestoneTrophyByCode('streak_100')!,
        milestoneTrophyByCode('ramadan_presence_2027')!,
        milestoneTrophyByCode('ramadan_khatam_2027')!,
        milestoneTrophyByCode('supporter_qurafy')!,
        milestoneTrophyByCode('first_pro_member')!,
      ];

      await tester.pumpWidget(
        _wrapWithTheme(
          QurafyTheme.light,
          SingleChildScrollView(
            child: Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: [
                for (final trophy in trophies)
                  TrophyBadge(
                    target: trophy.target,
                    tier: trophy.tier,
                    achieved: trophy.code != 'first_pro_member',
                    shape: trophy.shape,
                    icon: trophy.icon,
                    customLabel: trophy.customLabel,
                    crownCount: trophy.crownCount,
                    juzLevel: trophy.juzLevel,
                    activityLevel: trophy.activityLevel,
                    streakLevel: trophy.streakLevel,
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('30'), findsOneWidget);
      expect(find.text('600'), findsOneWidget);
      expect(find.text('1000'), findsOneWidget);
      expect(find.text('100'), findsOneWidget);
      expect(find.byType(TripleCrownBadge), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('TrophyBadge khatam gold crowns', () {
    testWidgets(
      'merender semua 10 lencana Khatam di tema terang/gelap, achieved/locked, dan berbagai ukuran',
      (tester) async {
        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            for (final size in const [26.0, 48.0, 64.0, 168.0]) {
              await tester.pumpWidget(
                _wrapWithTheme(
                  theme,
                  SingleChildScrollView(
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: [
                        for (final trophy in kKhatamTrophies)
                          TrophyBadge(
                            target: trophy.target,
                            tier: trophy.tier,
                            achieved: achieved,
                            shape: trophy.shape,
                            crownCount: trophy.crownCount,
                            size: size,
                          ),
                      ],
                    ),
                  ),
                ),
              );
              await tester.pump();

              expect(find.byType(TrophyBadge), findsNWidgets(10));
              for (var n = 1; n <= 10; n++) {
                expect(find.text('Ke-$n'), findsOneWidget);
              }
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );

    testWidgets(
      'TrophyRevealBadge merender lencana Khatam emas di ukuran 168 tanpa galat',
      (tester) async {
        final samples = [
          milestoneTrophyByCode('khatam_1')!,
          milestoneTrophyByCode('khatam_4')!,
          milestoneTrophyByCode('khatam_6')!,
          milestoneTrophyByCode('khatam_9')!,
          milestoneTrophyByCode('khatam_10')!,
        ];

        for (final achieved in [true, false]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              QurafyTheme.dark,
              SingleChildScrollView(
                child: Wrap(
                  spacing: 12.0,
                  runSpacing: 12.0,
                  children: [
                    for (final trophy in samples)
                      TrophyRevealBadge(
                        trophy: trophy,
                        achieved: achieved,
                        progress: 1.0,
                        ambientRotation: 0.25,
                        size: 168.0,
                      ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(TrophyRevealBadge), findsNWidgets(samples.length));
          expect(find.text('Ke-1'), findsOneWidget);
          expect(find.text('Ke-4'), findsOneWidget);
          expect(find.text('Ke-6'), findsOneWidget);
          expect(find.text('Ke-9'), findsOneWidget);
          expect(find.text('Ke-10'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('TrophyBadge juz family', () {
    testWidgets(
      'merender semua 7 lencana Juz di tema terang/gelap, achieved/locked, dan berbagai ukuran',
      (tester) async {
        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            for (final size in const [26.0, 48.0, 64.0, 168.0]) {
              await tester.pumpWidget(
                _wrapWithTheme(
                  theme,
                  SingleChildScrollView(
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: [
                        for (final trophy in kJuzTrophies)
                          TrophyBadge(
                            target: trophy.target,
                            tier: trophy.tier,
                            achieved: achieved,
                            shape: trophy.shape,
                            juzLevel: trophy.juzLevel,
                            size: size,
                          ),
                      ],
                    ),
                  ),
                ),
              );
              await tester.pump();

              expect(find.byType(TrophyBadge), findsNWidgets(7));
              for (final target in const [1, 5, 10, 15, 20, 25, 30]) {
                expect(find.text('$target'), findsOneWidget);
              }
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );

    testWidgets(
      'TrophyRevealBadge merender lencana Juz termasuk puncak 30 juz di ukuran 168 tanpa galat',
      (tester) async {
        final samples = [
          milestoneTrophyByCode('juz_1')!,
          milestoneTrophyByCode('juz_10')!,
          milestoneTrophyByCode('juz_20')!,
          milestoneTrophyByCode('juz_25')!,
          milestoneTrophyByCode('juz_30')!,
        ];

        for (final achieved in [true, false]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              QurafyTheme.dark,
              SingleChildScrollView(
                child: Wrap(
                  spacing: 12.0,
                  runSpacing: 12.0,
                  children: [
                    for (final trophy in samples)
                      TrophyRevealBadge(
                        trophy: trophy,
                        achieved: achieved,
                        progress: 1.0,
                        ambientRotation: 0.25,
                        size: 168.0,
                      ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(TrophyRevealBadge), findsNWidgets(samples.length));
          expect(find.text('1'), findsOneWidget);
          expect(find.text('10'), findsOneWidget);
          expect(find.text('20'), findsOneWidget);
          expect(find.text('25'), findsOneWidget);
          expect(find.text('30'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'localizedMilestoneTitle memisahkan juz_30 dari khatam_1 pada locale id dan en',
      (tester) async {
        final juz30 = milestoneTrophyByCode('juz_30')!;
        final khatam1 = milestoneTrophyByCode('khatam_1')!;

        for (final entry in <(Locale, String, String)>[
          (const Locale('id'), 'Khatam 30 juz', 'Khatam ke-1'),
          (const Locale('en'), '30-juz Khatam', 'Khatam #1'),
        ]) {
          late String juz30Title;
          late String khatam1Title;

          await tester.pumpWidget(
            MaterialApp(
              locale: entry.$1,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Builder(
                builder: (context) {
                  juz30Title = localizedMilestoneTitle(context, juz30);
                  khatam1Title = localizedMilestoneTitle(context, khatam1);
                  return const SizedBox.shrink();
                },
              ),
            ),
          );

          expect(juz30Title, entry.$2);
          expect(khatam1Title, entry.$3);
          expect(juz30Title, isNot(khatam1Title));
        }
      },
    );
  });

  group('TrophyBadge special custom family', () {
    testWidgets(
      'merender 4 lencana Special hasil redesain di tema terang/gelap, achieved/locked, dan berbagai ukuran',
      (tester) async {
        final specials = [
          milestoneTrophyByCode('pioneer_qurafy')!,
          milestoneTrophyByCode('dawn_guard')!,
          milestoneTrophyByCode('night_guard')!,
          milestoneTrophyByCode('supporter_qurafy')!,
        ];

        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            for (final size in const [26.0, 48.0, 64.0, 168.0]) {
              await tester.pumpWidget(
                _wrapWithTheme(
                  theme,
                  SingleChildScrollView(
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: [
                        for (final trophy in specials)
                          TrophyBadge(
                            target: trophy.target,
                            tier: trophy.tier,
                            achieved: achieved,
                            shape: trophy.shape,
                            icon: trophy.icon,
                            customLabel: trophy.customLabel,
                            imageAsset: trophy.imageAsset,
                            size: size,
                          ),
                      ],
                    ),
                  ),
                ),
              );
              await tester.pump();

              expect(find.byType(TrophyBadge), findsNWidgets(4));
              expect(find.byType(Image), findsOneWidget);
              expect(find.byType(Icon), findsOneWidget);
              expect(find.byIcon(LucideIcons.heartHandshake), findsOneWidget);
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );

    testWidgets(
      'TrophyRevealBadge merender 4 lencana Special hasil redesain di ukuran 168 tanpa galat',
      (tester) async {
        final specials = [
          milestoneTrophyByCode('pioneer_qurafy')!,
          milestoneTrophyByCode('dawn_guard')!,
          milestoneTrophyByCode('night_guard')!,
          milestoneTrophyByCode('supporter_qurafy')!,
        ];

        for (final achieved in [true, false]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              QurafyTheme.dark,
              SingleChildScrollView(
                child: Wrap(
                  spacing: 12.0,
                  runSpacing: 12.0,
                  children: [
                    for (final trophy in specials)
                      TrophyRevealBadge(
                        trophy: trophy,
                        achieved: achieved,
                        progress: 1.0,
                        ambientRotation: 0.25,
                        size: 168.0,
                      ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();

          expect(
            find.byType(TrophyRevealBadge),
            findsNWidgets(specials.length),
          );
          expect(find.byType(Image), findsOneWidget);
          expect(find.byType(Icon), findsOneWidget);
          expect(find.byIcon(LucideIcons.heartHandshake), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'Pendukung Qurafy memakai supporterGem dengan ikon heartHandshake di tengah (achieved/locked, terang/gelap)',
      (tester) async {
        final supporter = milestoneTrophyByCode('supporter_qurafy')!;

        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            for (final size in const [48.0, 64.0, 168.0]) {
              await tester.pumpWidget(
                _wrapWithTheme(
                  theme,
                  TrophyBadge(
                    target: supporter.target,
                    tier: supporter.tier,
                    achieved: achieved,
                    shape: supporter.shape,
                    icon: supporter.icon,
                    size: size,
                  ),
                ),
              );
              await tester.pump();

              expect(find.byType(TrophyBadge), findsOneWidget);
              expect(find.byIcon(LucideIcons.heartHandshake), findsOneWidget);
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );

    testWidgets(
      'Anggota Pro memakai sovereign berpoles halus dengan crown di tengah (achieved/locked, terang/gelap, 16/30/48/64/168 px)',
      (tester) async {
        final pro = milestoneTrophyByCode('first_pro_member')!;

        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            for (final size in const [16.0, 30.0, 48.0, 64.0, 168.0]) {
              await tester.pumpWidget(
                _wrapWithTheme(
                  theme,
                  TrophyBadge(
                    target: pro.target,
                    tier: pro.tier,
                    achieved: achieved,
                    shape: pro.shape,
                    icon: pro.icon,
                    size: size,
                  ),
                ),
              );
              await tester.pump();

              expect(find.byType(TrophyBadge), findsOneWidget);
              expect(find.byType(Icon), findsOneWidget);
              expect(find.byIcon(LucideIcons.crown), findsOneWidget);
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );

    testWidgets(
      'TrophyRevealBadge merender Anggota Pro (sovereign) di ukuran 168 tanpa galat',
      (tester) async {
        final pro = milestoneTrophyByCode('first_pro_member')!;

        for (final achieved in [true, false]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              QurafyTheme.dark,
              TrophyRevealBadge(
                trophy: pro,
                achieved: achieved,
                progress: 1.0,
                ambientRotation: 0.25,
                size: 168.0,
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(TrophyRevealBadge), findsOneWidget);
          expect(find.byIcon(LucideIcons.crown), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('TrophyBadge activity family', () {
    testWidgets(
      'merender semua 17 lencana Activity di tema terang/gelap, achieved/locked, dan berbagai ukuran',
      (tester) async {
        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            for (final size in const [26.0, 48.0, 64.0, 168.0]) {
              await tester.pumpWidget(
                _wrapWithTheme(
                  theme,
                  SingleChildScrollView(
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: [
                        for (final trophy in kActivityTrophies)
                          TrophyBadge(
                            target: trophy.target,
                            tier: trophy.tier,
                            achieved: achieved,
                            shape: trophy.shape,
                            activityLevel: trophy.activityLevel,
                            size: size,
                          ),
                      ],
                    ),
                  ),
                ),
              );
              await tester.pump();

              expect(find.byType(TrophyBadge), findsNWidgets(17));
              expect(find.byType(TripleCrownBadge), findsNothing);
              for (final trophy in kActivityTrophies) {
                expect(find.text('${trophy.target}'), findsOneWidget);
              }
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );

    testWidgets(
      'TrophyRevealBadge merender lencana Activity termasuk puncak 1000 jadwal di ukuran 168 tanpa galat',
      (tester) async {
        final samples = [
          milestoneTrophyByCode('activity_1')!,
          milestoneTrophyByCode('activity_100')!,
          milestoneTrophyByCode('activity_250')!,
          milestoneTrophyByCode('activity_400')!,
          milestoneTrophyByCode('activity_700')!,
          milestoneTrophyByCode('activity_1000')!,
        ];

        for (final achieved in [true, false]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              QurafyTheme.dark,
              SingleChildScrollView(
                child: Wrap(
                  spacing: 12.0,
                  runSpacing: 12.0,
                  children: [
                    for (final trophy in samples)
                      TrophyRevealBadge(
                        trophy: trophy,
                        achieved: achieved,
                        progress: 1.0,
                        ambientRotation: 0.25,
                        size: 168.0,
                      ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(TrophyRevealBadge), findsNWidgets(samples.length));
          expect(find.byType(TripleCrownBadge), findsNothing);
          expect(find.text('1'), findsOneWidget);
          expect(find.text('100'), findsOneWidget);
          expect(find.text('250'), findsOneWidget);
          expect(find.text('400'), findsOneWidget);
          expect(find.text('700'), findsOneWidget);
          expect(find.text('1000'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('TrophyBadge streak family', () {
    testWidgets(
      'merender semua 7 lencana Streak di tema terang/gelap, achieved/locked, dan berbagai ukuran',
      (tester) async {
        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            for (final size in const [26.0, 48.0, 64.0, 168.0]) {
              await tester.pumpWidget(
                _wrapWithTheme(
                  theme,
                  SingleChildScrollView(
                    child: Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: [
                        for (final trophy in kStreakTrophies)
                          TrophyBadge(
                            target: trophy.target,
                            tier: trophy.tier,
                            achieved: achieved,
                            shape: trophy.shape,
                            streakLevel: trophy.streakLevel,
                            size: size,
                          ),
                      ],
                    ),
                  ),
                ),
              );
              await tester.pump();

              expect(find.byType(TrophyBadge), findsNWidgets(7));
              expect(find.byType(TripleCrownBadge), findsNothing);
              for (final trophy in kStreakTrophies) {
                expect(find.text('${trophy.target}'), findsOneWidget);
              }
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );

    testWidgets(
      'shape generik shield/octagon/rosette/star tanpa streakLevel tetap merender normal',
      (tester) async {
        const genericTiers = [
          (10, TrophyTier.common, TrophyShape.shield),
          (20, TrophyTier.rare, TrophyShape.octagon),
          (40, TrophyTier.epic, TrophyShape.rosette),
          (75, TrophyTier.mythic, TrophyShape.star),
        ];

        for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
          for (final achieved in [true, false]) {
            await tester.pumpWidget(
              _wrapWithTheme(
                theme,
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: [
                    for (final item in genericTiers)
                      TrophyBadge(
                        target: item.$1,
                        tier: item.$2,
                        shape: item.$3,
                        achieved: achieved,
                        size: 48.0,
                      ),
                  ],
                ),
              ),
            );
            await tester.pump();

            expect(find.byType(TrophyBadge), findsNWidgets(4));
            for (final item in genericTiers) {
              expect(find.text('${item.$1}'), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'TrophyRevealBadge merender seluruh lencana Streak termasuk puncak streak_100 di ukuran 168 tanpa galat',
      (tester) async {
        for (final achieved in [true, false]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              QurafyTheme.dark,
              SingleChildScrollView(
                child: Wrap(
                  spacing: 12.0,
                  runSpacing: 12.0,
                  children: [
                    for (final trophy in kStreakTrophies)
                      TrophyRevealBadge(
                        trophy: trophy,
                        achieved: achieved,
                        progress: 1.0,
                        ambientRotation: 0.25,
                        size: 168.0,
                      ),
                  ],
                ),
              ),
            ),
          );
          await tester.pump();

          expect(
            find.byType(TrophyRevealBadge),
            findsNWidgets(kStreakTrophies.length),
          );
          expect(find.byType(TripleCrownBadge), findsNothing);
          for (final trophy in kStreakTrophies) {
            expect(find.text('${trophy.target}'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}

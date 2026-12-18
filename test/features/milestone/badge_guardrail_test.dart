import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/milestone_l10n.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/milestone_preview_card.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/milestone_trophy_tile.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Membangun aplikasi test ber-tema Qurafy berisi seluruh lencana dalam `Wrap`
/// di dalam `SingleChildScrollView` untuk memverifikasi render tanpa overflow.
Widget _buildRenderHarness({
  required ThemeData theme,
  required bool achieved,
  required double size,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: theme,
    home: Builder(
      builder: (context) {
        return Scaffold(
          backgroundColor: context.colors.paper,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Wrap(
              spacing: 12.0,
              runSpacing: 12.0,
              children: [
                for (final trophy in kAllTrophies)
                  KeyedSubtree(
                    key: ValueKey<String>('guardrail_${trophy.code}'),
                    child: TrophyBadge(
                      target: trophy.target,
                      tier: trophy.tier,
                      achieved: achieved,
                      shape: trophy.shape,
                      icon: trophy.icon,
                      customLabel: trophy.customLabel,
                      imageAsset: trophy.imageAsset,
                      crownCount: trophy.crownCount,
                      juzLevel: trophy.juzLevel,
                      activityLevel: trophy.activityLevel,
                      streakLevel: trophy.streakLevel,
                      size: size,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void main() {
  group('Milestone badge catalog guardrails', () {
    test('all trophies have non-empty unique codes resolvable by lookup', () {
      final codes = <String>[];
      for (final trophy in kAllTrophies) {
        expect(trophy.code, isNotNull);
        expect(trophy.code, isNotEmpty);
        codes.add(trophy.code!);
        expect(milestoneTrophyByCode(trophy.code!), same(trophy));
      }

      expect(codes.toSet().length, kAllTrophies.length);
    });

    test('each trophy family and combined catalog match exact counts', () {
      expect(kJuzTrophies, hasLength(7));
      expect(kActivityTrophies, hasLength(17));
      expect(kKhatamTrophies, hasLength(10));
      expect(kStreakTrophies, hasLength(7));
      expect(kSpecialTrophies, hasLength(7));
      expect(kAllTrophies, hasLength(48));

      final combined = <MilestoneTrophy>[
        ...kJuzTrophies,
        ...kActivityTrophies,
        ...kKhatamTrophies,
        ...kStreakTrophies,
        ...kSpecialTrophies,
      ];
      expect(kAllTrophies, orderedEquals(combined));
    });

    test('khatam trophies have sequential targets 1 through 10', () {
      expect(kKhatamTrophies, hasLength(10));
      for (var index = 0; index < 10; index++) {
        final expectedTarget = index + 1;
        final trophy = kKhatamTrophies[index];
        expect(trophy.target, expectedTarget);
        expect(trophy.crownCount, expectedTarget);
        expect(trophy.shape, TrophyShape.khatamCrown);
      }
    });

    test('juz trophies have unique shape/level identities separate from khatam and legacy defaults', () {
      const expectedTargets = [1, 5, 10, 15, 20, 25, 30];
      const forbiddenShapes = <TrophyShape>{
        TrophyShape.shield,
        TrophyShape.octagon,
        TrophyShape.rosette,
        TrophyShape.star,
        TrophyShape.crown,
        TrophyShape.khatamCrown,
        TrophyShape.ketupat,
        TrophyShape.ketupatKhatam,
        TrophyShape.tripleCrown,
        TrophyShape.activity,
        TrophyShape.streakRadiant,
      };

      expect(kJuzTrophies, hasLength(7));
      final identities = <(TrophyShape?, int?)>{};

      for (var index = 0; index < kJuzTrophies.length; index++) {
        final trophy = kJuzTrophies[index];
        final expectedTarget = expectedTargets[index];
        expect(trophy.target, expectedTarget);
        expect(trophy.code, 'juz_$expectedTarget');
        expect(trophy.shape, TrophyShape.juz);
        expect(trophy.juzLevel, index + 1);
        expect(forbiddenShapes.contains(trophy.shape), isFalse);
        identities.add((trophy.shape, trophy.juzLevel));
      }

      expect(identities, hasLength(7));

      for (final trophy in kAllTrophies) {
        if (!kJuzTrophies.contains(trophy)) {
          expect(trophy.shape, isNot(TrophyShape.juz));
        }
      }

      final juz30 = milestoneTrophyByCode('juz_30')!;
      final khatam1 = milestoneTrophyByCode('khatam_1')!;
      expect(juz30.shape, isNot(khatam1.shape));
      expect(juz30.shape, isNot(TrophyShape.crown));
      expect(juz30.label, '30 juz');
      expect(juz30.title, 'Khatam 30 juz');
      expect(juz30.title, isNot(khatam1.title));
      expect(juz30.label, isNot(khatam1.label));
    });

    test('activity trophies have 17 unique shape/level identities separate from other families and legacy defaults', () {
      const expectedTargets = [
        1,
        10,
        25,
        50,
        75,
        100,
        150,
        200,
        250,
        300,
        400,
        500,
        600,
        700,
        800,
        900,
        1000,
      ];
      const forbiddenShapes = <TrophyShape>{
        TrophyShape.shield,
        TrophyShape.octagon,
        TrophyShape.rosette,
        TrophyShape.star,
        TrophyShape.crown,
        TrophyShape.dome,
        TrophyShape.mihrab,
        TrophyShape.lantern,
        TrophyShape.shamsa,
        TrophyShape.khatamCrown,
        TrophyShape.juz,
        TrophyShape.ketupat,
        TrophyShape.ketupatKhatam,
        TrophyShape.sovereign,
        TrophyShape.supporterGem,
        TrophyShape.pioneerMedallion,
        TrophyShape.dawnHorizon,
        TrophyShape.nightLantern,
        TrophyShape.tripleCrown,
        TrophyShape.streakRadiant,
      };

      expect(kActivityTrophies, hasLength(17));
      final identities = <(TrophyShape?, int?)>{};

      for (var index = 0; index < kActivityTrophies.length; index++) {
        final trophy = kActivityTrophies[index];
        final expectedTarget = expectedTargets[index];
        expect(trophy.target, expectedTarget);
        expect(trophy.code, 'activity_$expectedTarget');
        expect(trophy.label, '$expectedTarget');
        expect(trophy.title, '$expectedTarget jadwal');
        expect(trophy.shape, TrophyShape.activity);
        expect(trophy.activityLevel, index + 1);
        expect(forbiddenShapes.contains(trophy.shape), isFalse);
        identities.add((trophy.shape, trophy.activityLevel));
      }

      expect(identities, hasLength(17));

      for (final trophy in kAllTrophies) {
        if (!kActivityTrophies.contains(trophy)) {
          expect(trophy.shape, isNot(TrophyShape.activity));
        }
      }

      final activity1000 = milestoneTrophyByCode('activity_1000')!;
      final khatam10 = milestoneTrophyByCode('khatam_10')!;
      final streak100 = milestoneTrophyByCode('streak_100')!;
      expect(activity1000.shape, TrophyShape.activity);
      expect(activity1000.activityLevel, 17);
      expect(activity1000.shape, isNot(TrophyShape.tripleCrown));
      expect(activity1000.shape, isNot(TrophyShape.khatamCrown));
      expect(activity1000.shape, isNot(TrophyShape.juz));
      expect(activity1000.shape, isNot(TrophyShape.crown));
      expect(activity1000.shape, isNot(khatam10.shape));
      expect(activity1000.shape, isNot(streak100.shape));
    });

    test('special trophies have 7 unique shapes (4 redesigned + ketupat + polished sovereign) separate from other families', () {
      const expectedShapes = <String, TrophyShape>{
        'pioneer_qurafy': TrophyShape.pioneerMedallion,
        'ramadan_khatam_2027': TrophyShape.ketupatKhatam,
        'dawn_guard': TrophyShape.dawnHorizon,
        'night_guard': TrophyShape.nightLantern,
        'ramadan_presence_2027': TrophyShape.ketupat,
        'supporter_qurafy': TrophyShape.supporterGem,
        'first_pro_member': TrophyShape.sovereign,
      };
      const forbiddenShapes = <TrophyShape>{
        TrophyShape.shield,
        TrophyShape.octagon,
        TrophyShape.rosette,
        TrophyShape.star,
        TrophyShape.crown,
        TrophyShape.dome,
        TrophyShape.mihrab,
        TrophyShape.lantern,
        TrophyShape.shamsa,
        TrophyShape.gem,
        TrophyShape.tripleCrown,
        TrophyShape.khatamCrown,
        TrophyShape.juz,
        TrophyShape.activity,
        TrophyShape.streakRadiant,
      };

      expect(kSpecialTrophies, hasLength(7));
      final specialShapes = <TrophyShape>{};

      for (final trophy in kSpecialTrophies) {
        expect(trophy.isSpecial, isTrue);
        expect(trophy.shape, isNotNull);
        expect(trophy.shape, expectedShapes[trophy.code]);
        expect(forbiddenShapes.contains(trophy.shape), isFalse);
        specialShapes.add(trophy.shape!);
      }

      expect(specialShapes, hasLength(7));

      final pioneer = milestoneTrophyByCode('pioneer_qurafy')!;
      expect(pioneer.imageAsset, 'assets/logo.png');

      final supporter = milestoneTrophyByCode('supporter_qurafy')!;
      expect(supporter.tier, TrophyTier.legendary);
      expect(supporter.shape, TrophyShape.supporterGem);
      expect(supporter.icon, LucideIcons.heartHandshake);
      expect(supporter.label, 'Pendukung');
      expect(supporter.title, 'Pendukung Qurafy');

      final proMember = milestoneTrophyByCode('first_pro_member')!;
      expect(proMember.tier, TrophyTier.legendary);
      expect(proMember.shape, TrophyShape.sovereign);
      expect(proMember.icon, LucideIcons.crown);
      expect(proMember.label, 'Pro');
      expect(proMember.title, 'Anggota Pro');

      for (final trophy in kAllTrophies) {
        if (!kSpecialTrophies.contains(trophy)) {
          expect(specialShapes.contains(trophy.shape), isFalse);
        }
      }
    });

    test('streak trophies have unique streakLevel 1..7, break 20/30 and 40/50 twins, replace streak_100 tripleCrown, and own shield/octagon/rosette/star exclusively', () {
      const expectedTargets = [10, 20, 30, 40, 50, 75, 100];
      const expectedShapes = [
        TrophyShape.shield,
        TrophyShape.octagon,
        TrophyShape.octagon,
        TrophyShape.rosette,
        TrophyShape.rosette,
        TrophyShape.star,
        TrophyShape.streakRadiant,
      ];
      const forbiddenPeakShapes = <TrophyShape>{
        TrophyShape.tripleCrown,
        TrophyShape.khatamCrown,
        TrophyShape.juz,
        TrophyShape.ketupat,
        TrophyShape.ketupatKhatam,
        TrophyShape.sovereign,
        TrophyShape.supporterGem,
        TrophyShape.pioneerMedallion,
        TrophyShape.dawnHorizon,
        TrophyShape.nightLantern,
        TrophyShape.activity,
        TrophyShape.crown,
      };
      const streakOwnedShapes = <TrophyShape>{
        TrophyShape.shield,
        TrophyShape.octagon,
        TrophyShape.rosette,
        TrophyShape.star,
        TrophyShape.streakRadiant,
      };

      expect(kStreakTrophies, hasLength(7));
      final levels = <int>{};
      final identities = <(TrophyShape?, int?)>{};

      for (var index = 0; index < kStreakTrophies.length; index++) {
        final trophy = kStreakTrophies[index];
        final expectedTarget = expectedTargets[index];
        expect(trophy.target, expectedTarget);
        expect(trophy.code, 'streak_$expectedTarget');
        expect(trophy.label, '$expectedTarget');
        expect(trophy.title, '$expectedTarget hari streak');
        expect(trophy.shape, expectedShapes[index]);
        expect(trophy.streakLevel, index + 1);
        levels.add(trophy.streakLevel!);
        identities.add((trophy.shape, trophy.streakLevel));
      }

      expect(levels, equals({1, 2, 3, 4, 5, 6, 7}));
      expect(identities, hasLength(7));

      final streak20 = milestoneTrophyByCode('streak_20')!;
      final streak30 = milestoneTrophyByCode('streak_30')!;
      final streak40 = milestoneTrophyByCode('streak_40')!;
      final streak50 = milestoneTrophyByCode('streak_50')!;
      expect(streak20.shape, TrophyShape.octagon);
      expect(streak30.shape, TrophyShape.octagon);
      expect(streak20.streakLevel, isNot(streak30.streakLevel));
      expect((
        streak20.shape,
        streak20.streakLevel,
      ), isNot((streak30.shape, streak30.streakLevel)));
      expect(streak40.shape, TrophyShape.rosette);
      expect(streak50.shape, TrophyShape.rosette);
      expect(streak40.streakLevel, isNot(streak50.streakLevel));
      expect((
        streak40.shape,
        streak40.streakLevel,
      ), isNot((streak50.shape, streak50.streakLevel)));

      final streak100 = milestoneTrophyByCode('streak_100')!;
      expect(streak100.tier, TrophyTier.legendary);
      expect(streak100.code, 'streak_100');
      expect(streak100.label, '100');
      expect(streak100.title, '100 hari streak');
      expect(streak100.shape, TrophyShape.streakRadiant);
      expect(streak100.streakLevel, 7);
      expect(forbiddenPeakShapes.contains(streak100.shape), isFalse);

      for (final trophy in kAllTrophies) {
        expect(trophy.shape, isNot(TrophyShape.tripleCrown));
        if (!kStreakTrophies.contains(trophy)) {
          expect(streakOwnedShapes.contains(trophy.shape), isFalse);
        }
      }
    });

    test('no legacy shapes are used anywhere in kAllTrophies (sovereign reserved solely for first_pro_member)', () {
      const legacyShapes = <TrophyShape>{
        TrophyShape.crown,
        TrophyShape.tripleCrown,
        TrophyShape.dome,
        TrophyShape.mihrab,
        TrophyShape.lantern,
        TrophyShape.shamsa,
        TrophyShape.gem,
        TrophyShape.gate,
        TrophyShape.celestial,
        TrophyShape.crescent,
      };

      for (final trophy in kAllTrophies) {
        expect(trophy.shape, isNotNull, reason: 'trophy=${trophy.code}');
        expect(
          legacyShapes.contains(trophy.shape),
          isFalse,
          reason:
              'trophy=${trophy.code} must not use legacy shape ${trophy.shape}',
        );
        if (trophy.shape == TrophyShape.sovereign) {
          expect(trophy.code, 'first_pro_member');
        }
      }
    });

    testWidgets(
      'all 48 trophies have consistent metadata and zero 2027 strings in UI labels, titles, and l10n (id & en)',
      (tester) async {
        for (final locale in const [Locale('id'), Locale('en')]) {
          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Builder(
                builder: (context) {
                  for (final trophy in kAllTrophies) {
                    final localizedTitle = localizedMilestoneTitle(
                      context,
                      trophy,
                    );
                    final localizedDesc = localizedMilestoneDescription(
                      context,
                      trophy,
                    );
                    expect(trophy.label, isNotEmpty);
                    expect(trophy.title, isNotEmpty);
                    expect(localizedTitle, isNotEmpty);
                    expect(localizedDesc, isNotEmpty);
                    expect(trophy.label, isNot(contains('2027')));
                    expect(trophy.title, isNot(contains('2027')));
                    expect(trophy.description ?? '', isNot(contains('2027')));
                    expect(localizedTitle, isNot(contains('2027')));
                    expect(localizedDesc, isNot(contains('2027')));
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          );
        }
      },
    );
  });

  group('Milestone badge render guardrails', () {
    for (final entry in <(String, ThemeData)>[
      ('light', QurafyTheme.light),
      ('dark', QurafyTheme.dark),
    ]) {
      for (final achieved in const [true, false]) {
        final status = achieved ? 'achieved' : 'locked';
        testWidgets(
          'renders all ${kAllTrophies.length} trophies at 48px without exception or overflow (${entry.$1}, $status)',
          (tester) async {
            final flutterErrors = <FlutterErrorDetails>[];
            final previousOnError = FlutterError.onError;
            FlutterError.onError = flutterErrors.add;
            addTearDown(() {
              FlutterError.onError = previousOnError;
            });

            tester.view.devicePixelRatio = 1.0;
            tester.view.physicalSize = const Size(400.0, 900.0);
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              _buildRenderHarness(
                theme: entry.$2,
                achieved: achieved,
                size: 48.0,
              ),
            );
            await tester.pump();

            for (final trophy in kAllTrophies) {
              final finder = find.byKey(
                ValueKey<String>('guardrail_${trophy.code}'),
              );
              expect(finder, findsOneWidget);
              final renderSize = tester.getSize(finder);
              expect(renderSize.width, greaterThan(0.0));
              expect(renderSize.height, greaterThan(0.0));
            }

            expect(tester.takeException(), isNull);
            expect(flutterErrors, isEmpty);
          },
        );
      }
    }

    for (final entry in <(String, ThemeData)>[
      ('light', QurafyTheme.light),
      ('dark', QurafyTheme.dark),
    ]) {
      for (final achieved in const [true, false]) {
        final status = achieved ? 'achieved' : 'locked';
        testWidgets(
          'renders sovereign Pro badge at 48px and 64px without exception or overflow (${entry.$1}, $status)',
          (tester) async {
            final pro = milestoneTrophyByCode('first_pro_member')!;
            final flutterErrors = <FlutterErrorDetails>[];
            final previousOnError = FlutterError.onError;
            FlutterError.onError = flutterErrors.add;
            addTearDown(() {
              FlutterError.onError = previousOnError;
            });

            await tester.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: const Locale('id'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: entry.$2,
                home: Scaffold(
                  body: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final size in const [48.0, 64.0])
                          KeyedSubtree(
                            key: ValueKey<String>('sovereign_${size.toInt()}'),
                            child: TrophyBadge(
                              target: pro.target,
                              tier: pro.tier,
                              achieved: achieved,
                              shape: pro.shape,
                              icon: pro.icon,
                              customLabel: pro.customLabel,
                              size: size,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(find.byType(TrophyBadge), findsNWidgets(2));
            expect(find.byIcon(LucideIcons.crown), findsNWidgets(2));
            expect(
              tester
                  .getSize(find.byKey(const ValueKey<String>('sovereign_48')))
                  .width,
              48.0,
            );
            expect(
              tester
                  .getSize(find.byKey(const ValueKey<String>('sovereign_64')))
                  .width,
              64.0,
            );
            expect(tester.takeException(), isNull);
            expect(flutterErrors, isEmpty);
          },
        );
      }
    }

    testWidgets(
      'call sites forward all TrophyBadge parameters and MilestonePreviewCard fits 320dp at textScale 1.3',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(320.0, 900.0);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final samples = [
          milestoneTrophyByCode('juz_30')!,
          milestoneTrophyByCode('activity_1000')!,
          milestoneTrophyByCode('khatam_10')!,
          milestoneTrophyByCode('streak_100')!,
          milestoneTrophyByCode('pioneer_qurafy')!,
          milestoneTrophyByCode('supporter_qurafy')!,
          milestoneTrophyByCode('first_pro_member')!,
        ];

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: QurafyTheme.light,
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(textScaler: const TextScaler.linear(1.3)),
                child: child!,
              );
            },
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    MilestonePreviewCard(
                      juzCompleted: 30,
                      schedulesCompleted: 1000,
                      khatamCount: 10,
                      currentStreak: 100,
                      unlockedSpecialTitles: const {
                        'Perintis Qurafy',
                        'Anggota Pro',
                      },
                      onSeeAll: () {},
                    ),
                    const SizedBox(height: 16.0),
                    const QfProMedalBadge(size: 48.0),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: [
                        for (final trophy in samples) ...[
                          KeyedSubtree(
                            key: ValueKey<String>('tile_${trophy.code}'),
                            child: SizedBox(
                              width: 90.0,
                              child: MilestoneTrophyTile(
                                trophy: trophy,
                                achieved: true,
                                isNext: false,
                                caption: 'Tercapai',
                                size: 64.0,
                              ),
                            ),
                          ),
                          KeyedSubtree(
                            key: ValueKey<String>('reveal_${trophy.code}'),
                            child: TrophyRevealBadge(
                              trophy: trophy,
                              achieved: true,
                              progress: 1.0,
                              ambientRotation: 0.0,
                              size: 168.0,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        for (final trophy in samples) {
          for (final prefix in const ['tile', 'reveal']) {
            final badge = tester.widget<TrophyBadge>(
              find.descendant(
                of: find.byKey(ValueKey<String>('${prefix}_${trophy.code}')),
                matching: find.byType(TrophyBadge),
              ),
            );
            expect(
              badge.shape,
              trophy.shape,
              reason: '${prefix}_${trophy.code}',
            );
            expect(badge.icon, trophy.icon, reason: '${prefix}_${trophy.code}');
            expect(
              badge.customLabel,
              trophy.customLabel,
              reason: '${prefix}_${trophy.code}',
            );
            expect(
              badge.imageAsset,
              trophy.imageAsset,
              reason: '${prefix}_${trophy.code}',
            );
            expect(
              badge.crownCount,
              trophy.crownCount,
              reason: '${prefix}_${trophy.code}',
            );
            expect(
              badge.juzLevel,
              trophy.juzLevel,
              reason: '${prefix}_${trophy.code}',
            );
            expect(
              badge.activityLevel,
              trophy.activityLevel,
              reason: '${prefix}_${trophy.code}',
            );
            expect(
              badge.streakLevel,
              trophy.streakLevel,
              reason: '${prefix}_${trophy.code}',
            );
          }
        }

        expect(find.text('2027'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

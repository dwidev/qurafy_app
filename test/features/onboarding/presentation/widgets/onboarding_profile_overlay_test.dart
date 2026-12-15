import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/onboarding/presentation/widgets/onboarding_profile_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _buildTestApp({
  Locale locale = const Locale('id'),
  ThemeData? theme,
  double textScale = 1.0,
  Widget? home,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: theme ?? QurafyTheme.light,
    builder: (context, child) {
      final mediaQuery = MediaQuery.of(context);
      return MediaQuery(
        data: mediaQuery.copyWith(textScaler: TextScaler.linear(textScale)),
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: home ?? const Scaffold(body: OnboardingProfileOverlay()),
  );
}

/// Menemukan tombol stepper berdasarkan kunci tooltip aksesibilitasnya.
Finder _stepButton(String label) => find.byKey(ValueKey(label));

/// Membuka langkah jenis kelamin dari langkah pertama.
Future<void> _openGenderStep(
  WidgetTester tester, {
  Locale locale = const Locale('id'),
  ThemeData? theme,
  double textScale = 1.0,
}) async {
  await tester.pumpWidget(
    _buildTestApp(locale: locale, theme: theme, textScale: textScale),
  );
  await tester.pumpAndSettle();
  final nextLabel = locale.languageCode == 'en' ? 'Next' : 'Lanjut';
  await tester.tap(find.text(nextLabel));
  await tester.pumpAndSettle();
}

/// Membuka langkah siklus haid setelah memilih opsi perempuan.
Future<void> _openHaidStep(
  WidgetTester tester, {
  Locale locale = const Locale('id'),
  ThemeData? theme,
  double textScale = 1.0,
}) async {
  await _openGenderStep(
    tester,
    locale: locale,
    theme: theme,
    textScale: textScale,
  );
  final femaleLabel = locale.languageCode == 'en' ? 'Female' : 'Perempuan';
  final nextLabel = locale.languageCode == 'en' ? 'Next' : 'Lanjut';
  await tester.tap(find.text(femaleLabel));
  await tester.pumpAndSettle();
  await tester.tap(find.text(nextLabel));
  await tester.pumpAndSettle();
}

void main() {
  group('OnboardingProfileOverlay', () {
    testWidgets('opens on the target step with 20 minutes and quick presets', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Target bacaan harian'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('menit per hari'), findsOneWidget);
      expect(find.text('10 mnt'), findsOneWidget);
      expect(find.text('30 mnt'), findsOneWidget);
      expect(find.text('45 mnt'), findsOneWidget);

      expect(find.text('Laki-laki'), findsNothing);
      expect(find.text('Kembali'), findsNothing);
    });

    testWidgets(
      'stepper moves by five minutes and quick presets use green gradient',
      (tester) async {
        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        final initialSelected = tester.widget<AnimatedContainer>(
          find.byKey(const ValueKey('target_preset_20')),
        );
        final initialDecoration = initialSelected.decoration! as BoxDecoration;
        expect(initialDecoration.color, isNull);
        expect(initialDecoration.gradient, isA<LinearGradient>());

        await tester.tap(_stepButton('Tambah target'));
        await tester.pumpAndSettle();
        expect(find.text('25'), findsOneWidget);

        await tester.tap(_stepButton('Kurangi target'));
        await tester.pumpAndSettle();
        expect(find.text('20'), findsOneWidget);

        await tester.tap(find.text('45 mnt'));
        await tester.pumpAndSettle();
        expect(find.text('45'), findsOneWidget);

        final pickedPreset = tester.widget<AnimatedContainer>(
          find.byKey(const ValueKey('target_preset_45')),
        );
        final pickedDecoration = pickedPreset.decoration! as BoxDecoration;
        final pickedGradient = pickedDecoration.gradient! as LinearGradient;
        expect(
          pickedGradient.colors.first.g,
          greaterThan(pickedGradient.colors.first.r),
        );
      },
    );

    testWidgets('stepper stops at the 5 minute bound', (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      for (var i = 0; i < 3; i++) {
        await tester.tap(_stepButton('Kurangi target'));
        await tester.pumpAndSettle();
      }
      expect(find.text('5'), findsOneWidget);
      expect(
        tester.widget<IconButton>(_stepButton('Kurangi target')).onPressed,
        isNull,
      );
    });

    testWidgets('gender step lists every option with its consequence', (
      tester,
    ) async {
      await _openGenderStep(tester);

      expect(find.text('Jenis kelamin'), findsOneWidget);
      expect(find.text('Laki-laki'), findsOneWidget);
      expect(
        find.text('Salat Dzuhur diganti salat Jumat di hari Jumat'),
        findsOneWidget,
      );
      expect(find.text('Perempuan'), findsOneWidget);
      expect(
        find.text('Setup tracker haid tersedia setelah ini'),
        findsOneWidget,
      );
      expect(find.text('Lebih suka tidak menjawab'), findsOneWidget);
      expect(find.text('Panduan standar, bisa diubah nanti'), findsOneWidget);

      await tester.tap(find.text('Laki-laki'));
      await tester.pumpAndSettle();
      final selectedGenderCard = tester.widget<AnimatedContainer>(
        find.byKey(const ValueKey('gender_option_male')),
      );
      final genderDecoration = selectedGenderCard.decoration! as BoxDecoration;
      final genderGradient = genderDecoration.gradient! as LinearGradient;
      expect(
        genderGradient.colors.first.g,
        greaterThan(genderGradient.colors.first.r),
      );
    });

    testWidgets('Kembali returns to previous steps and keeps chosen values', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('30 mnt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Siklus haid'), findsOneWidget);

      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Jenis kelamin'), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);

      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Target bacaan harian'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);
    });

    testWidgets('choosing female adds the cycle step before finishing', (
      tester,
    ) async {
      await _openGenderStep(tester);

      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();
      expect(find.text('Lanjut'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Siklus haid'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('haid_last_start_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('haid_cycle_rhythm_card')),
        findsOneWidget,
      );
      expect(find.text('Lama haid'), findsOneWidget);
      expect(find.text('Panjang siklus'), findsOneWidget);
      expect(find.text('Haid terakhir mulai'), findsOneWidget);
      expect(
        find.text('Bisa diubah kapan saja di Pengaturan.'),
        findsOneWidget,
      );
      expect(find.text('Mulai'), findsOneWidget);

      final lastStartCard = tester.widget<Container>(
        find.byKey(const ValueKey('haid_last_start_card')),
      );
      final lastStartDecoration = lastStartCard.decoration! as BoxDecoration;
      expect(lastStartDecoration.gradient, isA<LinearGradient>());
    });

    testWidgets('choosing a non-female option finishes in two steps', (
      tester,
    ) async {
      await _openGenderStep(tester);

      await tester.tap(find.text('Laki-laki'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      expect(find.text('Jenis kelamin'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cycle step steppers stay inside their bounds', (tester) async {
      await _openHaidStep(tester);

      expect(find.text('6 hari'), findsOneWidget);
      await tester.tap(_stepButton('Tambah lama haid'));
      await tester.pumpAndSettle();
      expect(find.text('7 hari'), findsOneWidget);

      for (var i = 0; i < 4; i++) {
        await tester.tap(_stepButton('Kurangi lama haid'));
        await tester.pumpAndSettle();
      }
      expect(find.text('3 hari'), findsOneWidget);
      expect(
        tester.widget<IconButton>(_stepButton('Kurangi lama haid')).onPressed,
        isNull,
      );

      expect(find.text('28 hari'), findsOneWidget);
      await tester.tap(_stepButton('Tambah panjang siklus'));
      await tester.pumpAndSettle();
      expect(find.text('29 hari'), findsOneWidget);
      await tester.tap(_stepButton('Kurangi panjang siklus'));
      await tester.pumpAndSettle();
      expect(find.text('28 hari'), findsOneWidget);
    });

    testWidgets('show presents a frosted blur overlay and Lewati closes it', (
      tester,
    ) async {
      var overlayCompleted = false;

      await tester.pumpWidget(
        _buildTestApp(
          theme: QurafyTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () async {
                    await OnboardingProfileOverlay.show(context);
                    overlayCompleted = true;
                  },
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Target bacaan harian'), findsOneWidget);

      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();

      expect(overlayCompleted, isTrue);
      expect(find.text('Target bacaan harian'), findsNothing);
    });

    testWidgets('show presents a frosted blur overlay in dark mode too', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildTestApp(
          theme: QurafyTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => OnboardingProfileOverlay.show(context),
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Target bacaan harian'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders all steps cleanly in dark mode', (tester) async {
      await _openHaidStep(tester, theme: QurafyTheme.dark);

      expect(find.text('Siklus haid'), findsOneWidget);
      expect(find.text('6 hari'), findsOneWidget);
      expect(find.text('28 hari'), findsOneWidget);
      expect(find.text('Mulai'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders localized copy across all steps in English', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp(locale: const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Daily reading target'), findsOneWidget);
      expect(find.text('minutes a day'), findsOneWidget);
      expect(find.text('30 min'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Gender'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Female'), findsOneWidget);

      await tester.tap(find.text('Female'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Cycle tracking'), findsOneWidget);
      expect(find.text('Cycle days'), findsOneWidget);
      expect(find.text('Cycle length'), findsOneWidget);
      expect(find.text('Last cycle started'), findsOneWidget);
      expect(find.text('Changeable any time in Settings.'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits cleanly on 320dp viewport at 1.3x text scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320.0, 568.0);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_buildTestApp(textScale: 1.3));
      await tester.pumpAndSettle();
      expect(find.text('Target bacaan harian'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Jenis kelamin'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Perempuan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Siklus haid'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

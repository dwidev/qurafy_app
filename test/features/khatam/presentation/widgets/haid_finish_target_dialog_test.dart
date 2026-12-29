import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/haid_palette.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_pause.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/haid_finish_target_dialog.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _wrapHost({
  required HaidFinishTargetDialogData data,
  required ValueChanged<HaidFinishSelection?> onResult,
  bool dark = false,
  Locale locale = const Locale('id'),
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: dark ? QurafyTheme.dark : QurafyTheme.light,
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: inner!,
    ),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              final result = await HaidFinishTargetDialog.show(
                context,
                data: data,
              );
              onResult(result);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id');
    await initializeDateFormatting('en');
  });

  final sampleData = HaidFinishTargetDialogData(
    haidDays: 5,
    planName: 'Khatam Ramadhan',
    originalTargetDate: DateTime(2027, 1, 12),
    shiftedTargetDate: DateTime(2027, 1, 17),
  );

  group('HaidFinishTargetDialog', () {
    testWidgets('requires explicit selection before enabling confirm action', (
      tester,
    ) async {
      HaidFinishSelection? picked;
      await tester.pumpWidget(
        _wrapHost(data: sampleData, onResult: (v) => picked = v),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Atur target khatam'), findsOneWidget);
      expect(find.text('Tetap target awal'), findsOneWidget);
      expect(find.text('Mundurkan target'), findsOneWidget);
      expect(
        find.text('Pilih salah satu opsi untuk melanjutkan.'),
        findsOneWidget,
      );

      final confirmBefore = tester.widget<QfButton>(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      expect(confirmBefore.onPressed, isNull);

      await tester.tap(find.byKey(const ValueKey('haid_finish_option_keep')));
      await tester.pumpAndSettle();

      expect(
        find.text('Pilih salah satu opsi untuk melanjutkan.'),
        findsNothing,
      );
      final confirmAfter = tester.widget<QfButton>(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      expect(confirmAfter.onPressed, isNotNull);

      await tester.ensureVisible(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      await tester.pumpAndSettle();

      expect(picked?.adjustment, HaidTargetAdjustment.keepOriginalTarget);
      expect(picked?.resumeOn, HaidResumeOn.tomorrow);
    });

    testWidgets('returns shiftTarget when user picks Mundurkan target', (
      tester,
    ) async {
      HaidFinishSelection? picked;
      await tester.pumpWidget(
        _wrapHost(data: sampleData, onResult: (v) => picked = v),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('haid_finish_option_shift')),
      );
      await tester.tap(find.byKey(const ValueKey('haid_finish_option_shift')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      await tester.pumpAndSettle();

      expect(picked?.adjustment, HaidTargetAdjustment.shiftTarget);
      expect(picked?.resumeOn, HaidResumeOn.tomorrow);
    });

    testWidgets('returns resumeOn today when user picks Hari ini', (
      tester,
    ) async {
      HaidFinishSelection? picked;
      await tester.pumpWidget(
        _wrapHost(data: sampleData, onResult: (v) => picked = v),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Lanjut baca mulai'), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Besok'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('haid_finish_option_shift')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('haid_finish_resume_today')),
      );
      await tester.tap(
        find.byKey(const ValueKey('haid_finish_resume_today')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('haid_finish_confirm_button')),
      );
      await tester.pumpAndSettle();

      expect(picked?.adjustment, HaidTargetAdjustment.shiftTarget);
      expect(picked?.resumeOn, HaidResumeOn.today);
    });

    testWidgets('returns null when user taps cancel', (tester) async {
      var callbackInvoked = false;
      HaidFinishSelection? picked;
      await tester.pumpWidget(
        _wrapHost(
          data: sampleData,
          onResult: (v) {
            callbackInvoked = true;
            picked = v;
          },
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('haid_finish_cancel_button')),
      );
      await tester.tap(find.byKey(const ValueKey('haid_finish_cancel_button')));
      await tester.pumpAndSettle();

      expect(callbackInvoked, isTrue);
      expect(picked, isNull);
    });

    testWidgets('renders English copy cleanly in dark mode', (tester) async {
      await tester.pumpWidget(
        _wrapHost(
          data: sampleData,
          onResult: (_) {},
          dark: true,
          locale: const Locale('en'),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Adjust khatam target'), findsOneWidget);
      expect(find.text('Keep original target'), findsOneWidget);
      expect(find.text('Shift target date'), findsOneWidget);
      expect(find.text('Resume reading from'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Tomorrow'), findsOneWidget);
      expect(find.text('End period'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('holds at 320dp width with 1.3x text scale', (tester) async {
      tester.view.physicalSize = const Size(320.0 * 2, 568.0 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrapHost(
          data: sampleData,
          onResult: (_) {},
          textScale: 1.3,
          disableAnimations: true,
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Tetap target awal'), findsOneWidget);
      expect(find.text('Mundurkan target'), findsOneWidget);
    });

    testWidgets(
      'option cards have no border and use pink right-to-left fade gradient',
      (tester) async {
        BoxDecoration decorationFor(String keyName) {
          final container = tester.widget<AnimatedContainer>(
            find
                .descendant(
                  of: find.byKey(ValueKey(keyName)),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          return container.decoration! as BoxDecoration;
        }

        await tester.pumpWidget(_wrapHost(data: sampleData, onResult: (_) {}));

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final unselectedKeep = decorationFor('haid_finish_option_keep');
        expect(unselectedKeep.border, isNull);
        final unselectedGradient = unselectedKeep.gradient! as LinearGradient;
        expect(unselectedGradient.begin, Alignment.centerRight);
        expect(unselectedGradient.end, Alignment.centerLeft);
        expect(unselectedGradient.colors.first, unselectedGradient.colors.last);
        expect(
          unselectedGradient.colors.first,
          Color.alphaBlend(
            HaidPalette.light.periodAccent.withValues(alpha: 0.06),
            QurafyColors.light.surface,
          ),
        );
        expect(
          unselectedGradient.colors.first.r,
          greaterThan(unselectedGradient.colors.first.g),
        );

        await tester.tap(find.byKey(const ValueKey('haid_finish_option_keep')));
        await tester.pumpAndSettle();

        final selectedKeep = decorationFor('haid_finish_option_keep');
        expect(selectedKeep.border, isNull);
        final selectedGradient = selectedKeep.gradient! as LinearGradient;
        expect(selectedGradient.begin, Alignment.centerRight);
        expect(selectedGradient.end, Alignment.centerLeft);
        expect(
          selectedGradient.colors.first,
          Color.alphaBlend(
            HaidPalette.light.periodAccent.withValues(alpha: 0.26),
            QurafyColors.light.surface,
          ),
        );
        expect(
          selectedGradient.colors.last,
          Color.alphaBlend(
            HaidPalette.light.periodAccent.withValues(alpha: 0.07),
            QurafyColors.light.surface,
          ),
        );
        expect(
          selectedGradient.colors.first.r,
          greaterThan(selectedGradient.colors.first.g),
        );
        expect(
          selectedGradient.colors.first,
          isNot(equals(selectedGradient.colors.last)),
        );
      },
    );

    testWidgets('option cards adapt pink gradient in dark mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapHost(data: sampleData, onResult: (_) {}, dark: true),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('haid_finish_option_shift')),
      );
      await tester.tap(find.byKey(const ValueKey('haid_finish_option_shift')));
      await tester.pumpAndSettle();

      final container = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const ValueKey('haid_finish_option_shift')),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.border, isNull);
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.centerRight);
      expect(gradient.end, Alignment.centerLeft);
      expect(
        gradient.colors.first,
        Color.alphaBlend(
          HaidPalette.dark.periodAccent.withValues(alpha: 0.32),
          QurafyColors.dark.surface,
        ),
      );
      expect(gradient.colors.first.r, greaterThan(gradient.colors.first.g));
    });
  });
}

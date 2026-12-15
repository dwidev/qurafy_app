import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';

import 'package:qurafy_app/features/haid/domain/haid_preview_store.dart';
import 'package:qurafy_app/features/haid/presentation/pages/haid_tracker_page.dart';
import 'package:qurafy_app/features/haid/presentation/widgets/haid_home_banner.dart';
import 'package:qurafy_app/features/haid/presentation/widgets/haid_prompt_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _wrap(
  Widget child, {
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: inner!,
    ),
    home: child,
  );
}

void main() {
  setUp(HaidPreviewStore.instance.resetForTest);

  group('HaidTrackerPage', () {
    testWidgets('inactive state shows cycle dial, status, and start action', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      expect(find.text('Tidak sedang haid'), findsOneWidget);
      expect(find.text('Tandai haid dimulai'), findsOneWidget);
      expect(find.text('Catatan siklus'), findsOneWidget);
      expect(find.text('Durasi haid'), findsOneWidget);
      expect(find.textContaining('Perkiraan haid berikutnya'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('marking started switches dial, status, button, and metric', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tandai haid dimulai'));
      await tester.pumpAndSettle();

      expect(find.text('Sedang haid'), findsOneWidget);
      expect(find.text('Jeda aktif'), findsOneWidget);
      expect(find.textContaining('Hari ke-1'), findsOneWidget);
      expect(find.text('Tandai haid selesai'), findsOneWidget);
      expect(find.text('Mulai dicatat'), findsOneWidget);
    });

    testWidgets('marking finished adds the cycle to chronicle', (tester) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tandai haid dimulai'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai haid selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Tidak sedang haid'), findsOneWidget);
      expect(find.text('1 hari'), findsOneWidget);
      expect(find.text('3 tercatat'), findsOneWidget);
    });

    testWidgets('preferences sheet flips preview toggles and updates summary', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      final store = HaidPreviewStore.instance;
      expect(store.remindersEnabled, isFalse);
      expect(store.quranNoticeEnabled, isTrue);
      expect(find.text('Pemberitahuan bacaan aktif'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Notifikasi & bacaan'), 120.0);
      await tester.tap(find.text('Notifikasi & bacaan'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(store.remindersEnabled, isTrue);

      await tester.tapAt(const Offset(20.0, 20.0));
      await tester.pumpAndSettle();

      expect(find.text('Pengingat siklus dan bacaan aktif'), findsOneWidget);
    });

    testWidgets('holds at 320dp with 1.3x text scale and reduced motion', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320.0 * 2, 568.0 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(const HaidTrackerPage(), textScale: 1.3, disableAnimations: true),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Tandai haid dimulai'), findsOneWidget);
    });
  });

  group('HaidHomeBanner', () {
    testWidgets('is invisible when no cycle is active', (tester) async {
      await tester.pumpWidget(_wrap(const Scaffold(body: HaidHomeBanner())));
      await tester.pumpAndSettle();

      expect(find.text('Pengingat salat sedang dijeda'), findsNothing);
    });

    testWidgets('announces paused khatam plan discreetly without word haid', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const Scaffold(body: HaidHomeBanner())));
      await tester.pumpAndSettle();

      HaidPreviewStore.instance.startToday();
      await tester.pumpAndSettle();

      expect(find.text('Pengingat salat sedang dijeda'), findsOneWidget);
      expect(find.text('Rencana khatam ikut dijeda'), findsOneWidget);
      expect(find.text('Lihat'), findsOneWidget);
      expect(find.textContaining('haid'), findsNothing);
      expect(find.textContaining('Haid'), findsNothing);
    });
  });

  group('HaidPromptOverlay', () {
    testWidgets('show() records not-yet answer without starting cycle', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => HaidPromptOverlay.show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Hari ini mulai haid?'), findsOneWidget);

      await tester.tap(find.text('Belum'));
      await tester.pumpAndSettle();

      final store = HaidPreviewStore.instance;
      expect(store.isActive, isFalse);
      expect(store.isPromptDue, isFalse);
    });

    testWidgets('yes pauses the khatam plan through show()', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => HaidPromptOverlay.show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, mulai haid'));
      await tester.pumpAndSettle();

      final store = HaidPreviewStore.instance;
      expect(store.isActive, isTrue);
      expect(store.isPlanPaused, isTrue);
      expect(store.isPromptDue, isFalse);
    });

    testWidgets('holds at 320dp with 1.3x text scale', (tester) async {
      tester.view.physicalSize = const Size(320.0 * 2, 568.0 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => HaidPromptOverlay.show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          textScale: 1.3,
          disableAnimations: true,
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Hari ini mulai haid?'), findsOneWidget);
      expect(find.text('Ya, mulai haid'), findsOneWidget);
      expect(find.text('Belum'), findsOneWidget);
    });
  });
}

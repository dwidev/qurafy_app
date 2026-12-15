import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/haid/domain/haid_preview_store.dart';
import 'package:qurafy_app/features/haid/presentation/pages/haid_tracker_page.dart';
import 'package:qurafy_app/features/haid/presentation/widgets/haid_home_banner.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: child,
  );
}

void main() {
  setUp(HaidPreviewStore.instance.resetForTest);

  group('HaidTrackerPage', () {
    testWidgets('inactive state offers to mark the cycle started', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      expect(find.text('Tidak sedang haid'), findsOneWidget);
      expect(find.text('Tandai haid dimulai'), findsOneWidget);
      // Riwayat dummy berisi dua siklus.
      expect(find.text('Riwayat'), findsOneWidget);
    });

    testWidgets('marking started switches status, button, and prediction', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tandai haid dimulai'));
      await tester.pumpAndSettle();

      expect(find.text('Sedang haid'), findsOneWidget);
      expect(find.textContaining('Hari ke-1'), findsOneWidget);
      expect(find.text('Tandai haid selesai'), findsOneWidget);
      // Perkiraan kosong selama sedang haid.
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('marking finished adds the cycle to history', (tester) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tandai haid dimulai'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tandai haid selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Tidak sedang haid'), findsOneWidget);
      // Satu siklus baru (1 hari) ditambahkan ke riwayat.
      expect(find.text('1 hari'), findsOneWidget);
    });

    testWidgets('toggles flip the preview settings', (tester) async {
      await tester.pumpWidget(_wrap(const HaidTrackerPage()));
      await tester.pumpAndSettle();

      final store = HaidPreviewStore.instance;
      expect(store.remindersEnabled, isFalse);
      expect(store.quranNoticeEnabled, isTrue);

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect(store.remindersEnabled, isTrue);
    });
  });

  group('HaidHomeBanner', () {
    testWidgets('is invisible when no cycle is active', (tester) async {
      await tester.pumpWidget(_wrap(const Scaffold(body: HaidHomeBanner())));
      await tester.pumpAndSettle();

      expect(find.text('Pengingat salat sedang dijeda'), findsNothing);
    });

    testWidgets('appears once a cycle is marked started', (tester) async {
      await tester.pumpWidget(_wrap(const Scaffold(body: HaidHomeBanner())));
      await tester.pumpAndSettle();

      HaidPreviewStore.instance.startToday();
      await tester.pumpAndSettle();

      expect(find.text('Pengingat salat sedang dijeda'), findsOneWidget);
      expect(find.text('Ketuk untuk melihat'), findsOneWidget);
    });
  });
}

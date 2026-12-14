import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/onboarding/presentation/widgets/onboarding_profile_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

Widget _buildTestApp() {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.dark,
    home: const Scaffold(body: OnboardingProfileOverlay()),
  );
}

void main() {
  group('OnboardingProfileOverlay', () {
    testWidgets('opens on the target step with 20 minutes preselected', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Mau baca berapa menit sehari?'), findsOneWidget);
      expect(find.text('20 menit'), findsOneWidget);

      // Langkah gender belum dirender sebelum Lanjut ditekan.
      expect(find.text('Laki-laki'), findsNothing);
    });

    testWidgets('Lanjut moves to the gender step, Mulai closes the overlay', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Laki-laki'), findsOneWidget);
      expect(find.text('Perempuan'), findsOneWidget);
      expect(find.text('Lebih suka tidak menjawab'), findsOneWidget);

      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      // Overlay ditutup di atas route kosong: tidak ada lagi isi overlay.
      expect(find.text('Laki-laki'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap a gender option selects it without advancing', (
      tester,
    ) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();

      // Tetap di langkah gender: pemilihan bukan aksi lanjut.
      expect(find.text('Perempuan'), findsOneWidget);
      expect(find.text('Mulai'), findsOneWidget);
    });
  });
}

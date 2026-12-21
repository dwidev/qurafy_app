import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/ramadan/presentation/widgets/ramadan_welcome_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'RamadanWelcomeOverlay tampil sekali per pengguna lalu bisa ditutup',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    key: const ValueKey('show_u1'),
                    onPressed: () => RamadanWelcomeOverlay.maybeShow(
                      context,
                      userId: 'u1',
                    ),
                    child: const Text('u1'),
                  ),
                  ElevatedButton(
                    key: const ValueKey('show_u2'),
                    onPressed: () => RamadanWelcomeOverlay.maybeShow(
                      context,
                      userId: 'u2',
                    ),
                    child: const Text('u2'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('show_u1')));
      await tester.pumpAndSettle();
      expect(find.byKey(RamadanWelcomeOverlay.overlayKey), findsOneWidget);
      expect(find.text('Marhaban ya Ramadan'), findsOneWidget);
      expect(find.text('رَمَضَان كَرِيم'), findsOneWidget);

      await tester.tap(find.byKey(RamadanWelcomeOverlay.ctaKey));
      await tester.pumpAndSettle();
      expect(find.byKey(RamadanWelcomeOverlay.overlayKey), findsNothing);

      await tester.tap(find.byKey(const ValueKey('show_u1')));
      await tester.pumpAndSettle();
      expect(find.byKey(RamadanWelcomeOverlay.overlayKey), findsNothing);

      await tester.tap(find.byKey(const ValueKey('show_u2')));
      await tester.pumpAndSettle();
      expect(find.byKey(RamadanWelcomeOverlay.overlayKey), findsOneWidget);
    },
  );
}

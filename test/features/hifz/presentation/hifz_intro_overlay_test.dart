import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/hifz/presentation/widgets/hifz_intro_overlay.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Overlay ini tidak bisa ditutup lewat ketukan latar, jadi tanpa tombol
/// kembali pengguna terjebak. Test menjaga tombol itu tetap ada, bekerja, dan
/// mengarahkan keluar dari layar hafalan (bawaan: dashboard).
void main() {
  testWidgets('tombol kembali menutup overlay, bukan ke layar hafalan', (
    tester,
  ) async {
    var backPressed = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showGeneralDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  pageBuilder: (_, _, _) => HifzIntroOverlay(
                    onBack: () {
                      backPressed = true;
                      Navigator.of(context).pop();
                    },
                  ),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HifzIntroOverlay), findsOneWidget);

    // Animasi overlay berulang tanpa henti, jadi jangan pumpAndSettle.
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(backPressed, isTrue);
    expect(find.byType(HifzIntroOverlay), findsNothing);
  });
}

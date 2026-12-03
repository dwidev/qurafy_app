import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/weekly_recap/presentation/widgets/weekly_recap_upsell_banner.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('renders intro copy and opens upgrade on tap', (tester) async {
    var dismissed = false;
    var upgraded = false;

    await tester.pumpWidget(
      _wrap(
        WeeklyRecapUpsellBanner(
          onDismiss: () => dismissed = true,
          onTapUpgrade: () => upgraded = true,
        ),
      ),
    );

    // Label + satu kalimat. Tidak ada CTA terpisah di kaki kartu: seluruh
    // permukaan kartu yang menjadi jalan ke paywall.
    expect(find.text('Rekap pekan lalu'), findsOneWidget);
    expect(find.text('Lihat ringkasan bacaan mingguanmu.'), findsOneWidget);
    expect(find.byType(QfProBadge), findsOneWidget);
    expect(find.text('Lihat Paket Pro'), findsNothing);

    // Seluruh kartu membuka upgrade.
    await tester.tap(find.text('Lihat ringkasan bacaan mingguanmu.'));
    await tester.pump();
    expect(upgraded, isTrue);

    // Tutup memanggil onDismiss.
    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pump();
    expect(dismissed, isTrue);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/notification/presentation/pages/notification_info_page.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

void main() {
  Widget wrap() {
    return MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: QurafyTheme.light,
      home: const NotificationInfoPage(),
    );
  }

  testWidgets('menjelaskan setiap pengaturan yang ada di halaman pengaturan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Tentang pengaturan notifikasi'), findsOneWidget);
    expect(find.text('Mutiara ayat harian'), findsOneWidget);
    expect(find.text('Kabar pencapaian'), findsOneWidget);
    expect(find.text('Pengingat harian'), findsOneWidget);
    expect(find.text('Jam kirim'), findsOneWidget);
    expect(find.text('Jelang akhir pekan'), findsOneWidget);
    expect(find.text('Ketika tertinggal'), findsOneWidget);
    expect(find.text('Jam ketika tertinggal'), findsOneWidget);
    expect(find.text('Kabar kelompok'), findsOneWidget);
    expect(find.text('Jam tenang'), findsOneWidget);

    // Jam bawaan yang disebut di halaman harus yang benar-benar dipakai.
    expect(find.textContaining('05.00'), findsOneWidget);
    expect(find.textContaining('22.00 sampai 04.30'), findsOneWidget);
    expect(find.textContaining('20.00'), findsOneWidget);
  });
}

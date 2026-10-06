import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/scan_qr_page.dart';

void main() {
  testWidgets(
    'scan QR: menampilkan bingkai + petunjuk, lalu mengembalikan grup',
    (tester) async {
      KhatamGroup? result;

      await tester.pumpWidget(
        MaterialApp(
          theme: QurafyTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    result = await ScanQrPage.show(context);
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Elemen visual kunci muncul.
      expect(find.text('Scan QR grup'), findsOneWidget);
      expect(find.text('Arahkan kamera ke QR grup'), findsOneWidget);
      expect(find.text('Masukkan kode manual'), findsOneWidget);

      // Setelah jeda "membidik", grup contoh dikembalikan (mock capture).
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(find.text('open'), findsOneWidget);
      expect(result?.id, GroupDummyData.estafetGroup.id);
    },
  );

  testWidgets('scan QR: tombol tutup mengembalikan null', (tester) async {
    KhatamGroup? result;
    var popped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await ScanQrPage.show(context);
                  popped = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Ketuk tombol tutup (ikon X di bar atas).
    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pumpAndSettle();

    expect(popped, isTrue);
    expect(result, isNull);
  });
}

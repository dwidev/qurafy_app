import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/khatam_group_home_page.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/join_by_code_dialog.dart';

void main() {
  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: const Scaffold(body: KhatamGroupHomePage()),
      ),
    );
  }

  testWidgets('skenario kosong: tampil hero, dua mode, dan dua aksi', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();

    // Buka pemilih state demo, lalu pilih "Belum punya grup".
    await _pickScenario(tester, 'Belum punya grup');

    expect(find.text('Buat grup baru'), findsOneWidget);
    expect(find.text('Masukkan kode'), findsOneWidget);
    expect(find.text('Scan QR'), findsOneWidget);
    expect(find.text('DUA CARA MEMBACA'), findsOneWidget);
    expect(find.text('Estafet'), findsOneWidget);
    expect(find.text('Khatam Bersama'), findsOneWidget);
  });

  testWidgets('ketuk Estafet: membuka info cara kerja, bukan buat grup', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await _pickScenario(tester, 'Belum punya grup');

    await tester.tap(find.text('Estafet'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Sheet penjelasan tampil, lengkap dengan langkah cara kerjanya.
    expect(find.text('CARA KERJANYA'), findsOneWidget);
    expect(find.text('Mengerti'), findsOneWidget);
    // Tidak ada form Buat grup yang terbuka.
    expect(find.text('Buat Khatam Bareng'), findsNothing);
  });

  testWidgets('ketuk Khatam Bersama: membuka info cara kerja', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await _pickScenario(tester, 'Belum punya grup');

    await tester.tap(find.text('Khatam Bersama'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('CARA KERJANYA'), findsOneWidget);
    expect(find.text('Mengerti'), findsOneWidget);
    expect(find.textContaining('M dari N'), findsOneWidget);
  });

  testWidgets(
    'join by code: kode dikenal menampilkan grup untuk dikonfirmasi',
    (tester) async {
      tester.view.physicalSize = const Size(1320, 2868);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: QurafyTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => JoinByCodeDialog.show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'GRP-8FA2-31KD');
      await tester.tap(find.text('Cari grup'));
      await tester.pumpAndSettle();

      expect(find.text('Grup ditemukan'), findsOneWidget);
      expect(find.text('Khatam Keluarga'), findsOneWidget);
      expect(find.text('Gabung grup'), findsOneWidget);
    },
  );

  testWidgets('join by code: kode tak dikenal menampilkan peringatan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => JoinByCodeDialog.show(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'GRP-0000-0000');
    await tester.tap(find.text('Cari grup'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Kode tidak dikenali'), findsOneWidget);
  });

  test('kode unik stabil dan bisa dicari balik', () {
    final code = GroupDummyData.codeFor(GroupDummyData.estafetGroup);
    expect(code, 'GRP-8FA2-31KD');
    expect(GroupDummyData.groupForCode(code)?.id, 'grp-estafet-1');
    // Format kode selalu GRP-XXXX-XXXX.
    expect(RegExp(r'^GRP-[A-Z0-9]{4}-[A-Z0-9]{4}$').hasMatch(code), isTrue);
  });

  testWidgets('layar pembuka menampilkan daftar riwayat grup langsung', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();

    // Buka skenario "Belum punya grup" → layar pembuka.
    await _pickScenario(tester, 'Belum punya grup');

    // Riwayat tampil sebagai seksi langsung di bawah kode/QR, bukan tombol.
    expect(find.text('RIWAYAT GRUP'), findsOneWidget);
    expect(
      find.text(GroupDummyData.historyGroups.first.name),
      findsOneWidget,
    );
    // Karena ada lebih dari 3 grup contoh → tautan "Lihat semua" muncul.
    expect(find.text('Lihat semua riwayat'), findsOneWidget);
  });
}

/// Buka pemilih state demo lalu pilih opsi [label].
///
/// Sengaja memakai `pump` bertahap, bukan `pumpAndSettle`: halaman detail
/// punya indikator progres yang bisa membuat `pumpAndSettle` menunggu lama.
Future<void> _pickScenario(WidgetTester tester, String label) async {
  await tester.tap(find.byIcon(LucideIcons.flaskConical).last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

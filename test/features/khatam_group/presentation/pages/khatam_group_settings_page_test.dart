import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/khatam_group_settings_page.dart';

void main() {
  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      () => GroupDummyData.detailScenario = GroupDetailScenario.normal,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: KhatamGroupSettingsPage(groupId: GroupDummyData.estafetGroup.id),
      ),
    );
    // Pemuatan cubit + frame.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('grup Estafet: nama bawaan terisi di kolom kelola grup', (
    tester,
  ) async {
    await pumpSettings(tester);

    expect(find.text('Nama grup'), findsOneWidget);
    // Nama grup contoh ada di kolom teks.
    expect(
      find.widgetWithText(TextField, GroupDummyData.estafetGroup.name),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('hanya kelola grup — privasi & keluar tidak di sini', (
    tester,
  ) async {
    await pumpSettings(tester);

    // Layar ini murni identitas grup.
    expect(find.text('Tanggal target'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
    // Privasi pindah ke layar sendiri; keluar grup punya gerbang di Detail.
    expect(find.textContaining('kemajuanku'), findsNothing);
    expect(find.text('Keluar grup'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mengubah nama lalu Simpan memperbarui judul di layar', (
    tester,
  ) async {
    await pumpSettings(tester);

    final field = find.byType(TextField);
    await tester.enterText(field, 'Khatam Keluarga Baru');
    await tester.pump();

    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.textContaining('Nama grup diperbarui'), findsOneWidget);
    // Nama baru tetap di kolom (tidak ter-reset oleh rebuild state).
    expect(
      find.widgetWithText(TextField, 'Khatam Keluarga Baru'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol Simpan nonaktif sebelum ada perubahan nama', (
    tester,
  ) async {
    await pumpSettings(tester);

    // Belum diubah → tombol Simpan nonaktif (onPressed null).
    final saveButton = tester.widget<ElevatedButton>(
      find
          .ancestor(
            of: find.text('Simpan'),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first,
    );
    expect(saveButton.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('baris tanggal target menampilkan tanggal grup', (tester) async {
    await pumpSettings(tester);

    expect(find.text('Tanggal target'), findsOneWidget);
    // Subjudul tanggal berformat "D Bulan YYYY".
    expect(find.textContaining(RegExp(r'\d{4}$')), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

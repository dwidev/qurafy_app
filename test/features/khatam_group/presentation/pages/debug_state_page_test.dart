import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/my_group/my_group_cubit.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/debug_state_page.dart';

void main() {
  GroupScenario? pickedCreate;
  GroupTurnScenario? pickedTurn;
  GroupDetailScenario? pickedDetail;

  setUp(() {
    pickedCreate = null;
    pickedTurn = null;
    pickedDetail = null;
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: DebugStatePage(
          onPickCreate: (s) => pickedCreate = s,
          onPickTurn: (s) => pickedTurn = s,
          onPickDetail: (s) => pickedDetail = s,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('halaman penuh menampilkan tiga kelompok', (tester) async {
    await pumpPage(tester);

    expect(find.text('Simulasi state'), findsOneWidget);
    expect(find.text('Flow create'), findsOneWidget);
    expect(find.text('Flow grup jalan'), findsOneWidget);

    // "Kondisi app" ada di bawah lipatan — gulir dulu untuk membangunnya.
    await tester.scrollUntilVisible(
      find.text('Kondisi app'),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kondisi app'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keadaan "ruang tunggu" hanya muncul sekali (Flow create)', (
    tester,
  ) async {
    await pumpPage(tester);

    // Ruang tunggu punya satu jalan masuk: "Anggota menunggu host" di Flow
    // create. Tidak boleh ada opsi lobby kedua di "Kondisi app".
    expect(find.text('Anggota menunggu host'), findsOneWidget);
    expect(find.text('Ruang tunggu (lobby)'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tak ada opsi grup terarsip di daftar debug', (tester) async {
    await pumpPage(tester);

    expect(find.text('Grup terarsip'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('debug murni Estafet — tak ada opsi khusus grup Bersama', (
    tester,
  ) async {
    await pumpPage(tester);

    // Grup Bersama sengaja belum masuk debug: UI-nya akan disusun terpisah.
    expect(find.textContaining('Bersama'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('memilih opsi memanggil callback lalu menutup halaman', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.scrollUntilVisible(
      find.text('Gagal memuat'),
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Gagal memuat'));
    await tester.pumpAndSettle();

    expect(pickedDetail, GroupDetailScenario.error);
    // Halaman ditutup setelah memilih.
    expect(find.text('Simulasi state'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opsi Flow create memanggil onPickCreate yang tepat', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Belum punya grup'));
    await tester.pumpAndSettle();

    expect(pickedCreate, GroupScenario.empty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opsi Flow grup jalan memanggil onPickTurn yang tepat', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Giliranku berjalan'));
    await tester.pumpAndSettle();

    expect(pickedTurn, GroupTurnScenario.normal);
    expect(tester.takeException(), isNull);
  });
}

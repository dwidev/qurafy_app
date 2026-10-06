import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/khatam_group_manage_invite_page.dart';

void main() {
  Future<void> pumpInvite(WidgetTester tester) async {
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
        home: KhatamGroupManageInvitePage(
          groupId: GroupDummyData.estafetGroup.id,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('memakai kartu undangan (QR/kode) seperti ruang tunggu host', (
    tester,
  ) async {
    await pumpInvite(tester);

    expect(find.text('Undang anggota'), findsWidgets);
    // Kode unik undangan grup contoh tampil.
    expect(
      find.text(GroupDummyData.codeFor(GroupDummyData.estafetGroup)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ada tombol "Stop undangan", bukan tombol mulai', (tester) async {
    await pumpInvite(tester);

    expect(find.text('Stop undangan'), findsOneWidget);
    expect(find.text('Mulai grup sekarang'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stop undangan → dialog konfirmasi, lalu undangan ditutup', (
    tester,
  ) async {
    await pumpInvite(tester);

    await tester.tap(find.text('Stop undangan'));
    await tester.pumpAndSettle();

    // Dialog muncul.
    expect(find.textContaining('Grup tetap berjalan'), findsOneWidget);

    // Konfirmasi.
    await tester.tap(find.text('Stop undangan').last);
    await tester.pumpAndSettle();

    // Undangan ditutup: label nonaktif muncul & tombol berganti.
    expect(find.text('Undangan ditutup'), findsWidgets);
    expect(find.text('Buka undangan lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

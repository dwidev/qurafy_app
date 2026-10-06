import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/group_history_detail_page.dart';

void main() {
  Future<void> pumpDetail(WidgetTester tester, {String? groupId}) async {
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
        home: GroupHistoryDetailPage(
          groupId:
              groupId ?? GroupDummyData.historyGroups.first.id,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('menampilkan grup riwayat + tombol lihat analitik', (
    tester,
  ) async {
    await pumpDetail(tester);

    expect(find.text('Riwayat grup'), findsOneWidget);
    expect(find.text(GroupDummyData.historyGroups.first.name), findsOneWidget);
    expect(find.text('Lihat analitik grup'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('read-only: tak ada tombol yang mengubah grup', (tester) async {
    await pumpDetail(tester);

    expect(find.text('Pulihkan grup'), findsNothing);
    expect(find.text('Keluar grup'), findsNothing);
    expect(find.text('Undang anggota'), findsNothing);
    expect(
      find.text('Riwayat ini hanya untuk dikenang — tak ada yang bisa diubah '
          'dari sini.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('grup tuntas → label khatam tuntas', (tester) async {
    await pumpDetail(tester);

    // Grup riwayat pertama (Khatam Ramadan 1446) progresnya 100%.
    expect(find.text('KHATAM TUNTAS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grup keluar di tengah → tanpa label khatam tuntas', (
    tester,
  ) async {
    await pumpDetail(tester, groupId: 'grp-hist-left');

    expect(find.text('KHATAM TUNTAS'), findsNothing);
    // Label status "Keluar" tampil pada baris status (teks bergabung).
    expect(find.textContaining('Keluar'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/group_history_page.dart';

void main() {
  Future<void> pumpHistory(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: QurafyTheme.light, home: const GroupHistoryPage()),
    );
    await tester.pump();
  }

  testWidgets('menampilkan judul dan grup riwayat', (tester) async {
    await pumpHistory(tester);

    expect(find.text('Riwayat grup'), findsOneWidget);
    // Setidaknya satu grup contoh tampil.
    expect(
      find.text(GroupDummyData.historyGroups.first.name),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('menampilkan label status (Tuntas/Keluar/Diarsipkan)', (
    tester,
  ) async {
    await pumpHistory(tester);

    expect(find.text('Tuntas'), findsWidgets);
    expect(find.text('Keluar'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pencarian menyaring baris riwayat', (tester) async {
    await pumpHistory(tester);

    await tester.enterText(find.byType(TextField), 'zzz-tidak-ada');
    await tester.pump();

    expect(find.text('Tak ada grup yang cocok'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pencarian yang cocok mengembalikan baris', (tester) async {
    await pumpHistory(tester);

    await tester.enterText(find.byType(TextField), 'Ramadan');
    await tester.pump();

    expect(find.text('Khatam Ramadan 1446'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

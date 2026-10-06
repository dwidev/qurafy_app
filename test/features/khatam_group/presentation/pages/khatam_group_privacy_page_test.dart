import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/khatam_group_privacy_page.dart';

void main() {
  Future<void> pumpPrivacy(WidgetTester tester) async {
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
        home: KhatamGroupPrivacyPage(groupId: GroupDummyData.estafetGroup.id),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('menampilkan sakelar visibilitas kemajuan', (tester) async {
    await pumpPrivacy(tester);

    expect(find.text('Privasi'), findsOneWidget);
    expect(find.text('Tampilkan kemajuanku ke grup'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mengetuk sakelar membalik visibilitas', (tester) async {
    await pumpPrivacy(tester);

    Switch sw() => tester.widget<Switch>(find.byType(Switch));
    expect(sw().value, isFalse, reason: 'bawaan mati');

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(sw().value, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tak ada pengaturan grup di layar privasi', (tester) async {
    await pumpPrivacy(tester);

    expect(find.text('Nama grup'), findsNothing);
    expect(find.text('Tanggal target'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

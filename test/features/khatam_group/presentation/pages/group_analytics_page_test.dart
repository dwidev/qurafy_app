import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/group_analytics_page.dart';

void main() {
  Future<void> pumpAnalytics(WidgetTester tester) async {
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
        home: GroupAnalyticsPage(groupId: GroupDummyData.estafetGroup.id),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('menampilkan judul dan hero kemajuan kelompok', (tester) async {
    await pumpAnalytics(tester);

    expect(find.text('Analitik grup'), findsOneWidget);
    expect(find.text(GroupDummyData.estafetGroup.name), findsOneWidget);
    expect(find.text('KEMAJUAN KELOMPOK'), findsOneWidget);
    // Hero menyatukan empat fakta pendukung dalam satu blok.
    expect(find.text('rentetan saat ini'), findsOneWidget);
    expect(find.text('rentetan terpanjang'), findsOneWidget);
    expect(find.text('rata-rata per hari'), findsOneWidget);
    expect(find.text('tuntas dibaca'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grafik progres menampilkan garis target & sorotan hari ini', (
    tester,
  ) async {
    await pumpAnalytics(tester);

    expect(find.text('PROGRES HARIAN'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Target 100%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kepala menampilkan chip mode & rentang hari', (tester) async {
    await pumpAnalytics(tester);

    expect(find.text(GroupDummyData.estafetGroup.mode.label), findsWidgets);
    expect(find.textContaining('hari'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menampilkan seksi sebaran porsi & ringkasan kontribusi', (
    tester,
  ) async {
    await pumpAnalytics(tester);

    expect(find.text('SEBARAN PORSI'), findsOneWidget);
    // Kedua seksi bawah perlu digulir untuk dijangkau.
    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 12; i++) {
      await tester.drag(list, const Offset(0, -600));
      await tester.pump();
      if (find.text('RINGKASAN KONTRIBUSI').evaluate().isNotEmpty) break;
    }
    expect(find.text('RINGKASAN KONTRIBUSI'), findsOneWidget);
    // Penegasan anti-peringkat ikut tampil.
    expect(
      find.text('Ditampilkan setara, tanpa urutan atau peringkat.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('menampilkan ikhtisar bacaan & daftar surah', (tester) async {
    await pumpAnalytics(tester);

    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 8; i++) {
      await tester.drag(list, const Offset(0, -600));
      await tester.pump();
      if (find.text('IKHTISAR BACAAN').evaluate().isNotEmpty) break;
    }

    expect(find.text('IKHTISAR BACAAN'), findsOneWidget);
    expect(find.text('Surah yang dibaca bersama'), findsOneWidget);
    expect(find.text('ayat tuntas'), findsOneWidget);
    expect(find.text('surah disentuh'), findsOneWidget);
    expect(find.text('hari aktif'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail bacaan per anggota bisa dibuka & menampilkan ayat', (
    tester,
  ) async {
    await pumpAnalytics(tester);

    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 8; i++) {
      await tester.drag(list, const Offset(0, -600));
      await tester.pump();
      if (find.text('BACAAN PER ANGGOTA').evaluate().isNotEmpty) break;
    }
    expect(find.text('BACAAN PER ANGGOTA'), findsOneWidget);

    // "Kamu" punya porsi berjalan di papan contoh (Al-Baqarah 41 – 60).
    final kamu = find.text('Kamu');
    expect(kamu, findsWidgets);
    await tester.tap(kamu.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Al-Baqarah 41 – 60'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('anggota tanpa consent → progres disembunyikan, tanpa angka', (
    tester,
  ) async {
    await pumpAnalytics(tester);

    // Bagian kontribusi ada di bawah lipatan; gulir sampai terbangun.
    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 10; i++) {
      await tester.drag(list, const Offset(0, -600));
      await tester.pump();
      if (find.text('Progres disembunyikan').evaluate().isNotEmpty) break;
    }

    // Grup Estafet contoh punya dua anggota tanpa consent (Fajar, Rizki).
    expect(find.text('Progres disembunyikan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tak ada kata berperingkat di layar', (tester) async {
    await pumpAnalytics(tester);

    for (final word in ['Peringkat', 'Terbaik', 'Juara', 'Ranking']) {
      expect(find.text(word), findsNothing, reason: 'tak boleh ada "$word"');
    }
    expect(tester.takeException(), isNull);
  });
}

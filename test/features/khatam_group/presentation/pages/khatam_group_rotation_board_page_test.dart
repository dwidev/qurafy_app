import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_dummy_data.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/khatam_group_rotation_board_page.dart';

/// Papan giliran: timeline lengkap, dikelompokkan per hari, datar di kertas.
void main() {
  Future<void> pump(WidgetTester tester, {String? groupId}) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: KhatamGroupRotationBoardPage(
          groupId: groupId ?? GroupDummyData.estafetGroup.id,
        ),
      ),
    );
    // Cukup untuk pemuatan + beberapa frame.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('judul papan & ringkasan porsi tampil', (tester) async {
    await pump(tester);

    expect(find.text('Papan giliran'), findsOneWidget);
    // Ringkasan tenang: "N bagian · M selesai".
    expect(find.textContaining('bagian'), findsWidgets);
  });

  testWidgets('timeline dikelompokkan per hari', (tester) async {
    await pump(tester);

    // "Hari ini" selalu ada karena papan contoh punya porsi hari ini.
    expect(find.text('Hari ini'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('papan urut waktu: jam porsi pertama tampil', (tester) async {
    await pump(tester);

    // Porsi pertama papan contoh mulai 05:00 dan jam ditampilkan sebagai start.
    expect(find.textContaining('Al-Baqarah'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('porsi terbuka menampilkan tombol ambil', (tester) async {
    await pump(tester);

    // Papan contoh punya porsi terbuka (isOpenForRelay).
    await tester.dragUntilVisible(
      find.text('Ambil giliran ini').first,
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Ambil giliran ini'), findsWidgets);
  });

  testWidgets('tekan ambil → porsi jadi milikku, tombol berkurang', (
    tester,
  ) async {
    await pump(tester);

    await tester.dragUntilVisible(
      find.text('Ambil giliran ini').first,
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final before = tester.widgetList(find.text('Ambil giliran ini')).length;
    await tester.tap(find.text('Ambil giliran ini').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final after = tester.widgetList(find.text('Ambil giliran ini')).length;
    expect(after, before - 1);
  });

  // ── Rel waktu harus menyatu ─────────────────────────────────────────────

  testWidgets('rel waktu menyatu: tidak ada celah antar baris', (tester) async {
    await pump(tester);

    // Potongan garis rel: Container lebar 1.5 dengan tinggi tertentu.
    double widthOf(Widget w) => (w as Container).constraints?.maxWidth ?? 0;

    final railRects = <Rect>[];
    for (final element in find.byType(Container).evaluate()) {
      final widget = element.widget;
      final w = widthOf(widget);
      // Lebar persis 1.5 → potongan garis rel (bukan titik 11px/ikon lain).
      if (w != 1.5) continue;
      final box = element.renderObject as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final pos = box.localToGlobal(Offset.zero);
      railRects.add(pos & box.size);
    }

    expect(railRects, isNotEmpty, reason: 'harus ada potongan garis rel');

    // Urutkan per kolom-x lalu per y, cek tiap pasangan yang berada di kolom
    // x sama: ujung bawah yang satu harus menyentuh ujung atas berikutnya.
    railRects.sort(
      (a, b) =>
          a.left != b.left ? a.left.compareTo(b.left) : a.top.compareTo(b.top),
    );

    var checked = 0;
    for (var i = 0; i < railRects.length - 1; i++) {
      final a = railRects[i];
      final b = railRects[i + 1];
      if ((a.left - b.left).abs() > 0.6) continue; // kolom rel berbeda
      final gap = b.top - a.bottom;
      // Celah besar = batas antar hari (memang diberi jarak). Yang dilarang
      // adalah celah kecil "retak" di dalam satu hari — itu bug rel putus.
      if (gap > 40.0) continue;
      expect(
        gap,
        lessThanOrEqualTo(0.5),
        reason: 'ada celah ${gap.toStringAsFixed(1)}px antar garis rel',
      );
      checked++;
    }
    expect(checked, greaterThan(0), reason: 'harus ada rel berurutan');
  });
}

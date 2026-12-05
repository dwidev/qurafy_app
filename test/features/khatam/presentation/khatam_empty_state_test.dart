import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam/presentation/utils/khatam_plan_templates.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/khatam_empty_state.dart';

import '../../../support/localized_test_app.dart';

/// Layar kosong Khatam Planner harus utuh di layar sempit (iPhone SE, 320px):
/// inilah lebar tempat label seksi dan baris template paling gampang meluber.
void main() {
  for (final size in <List<double>>[
    [320.0, 640.0],
    [390.0, 844.0],
  ]) {
    final w = size[0];
    final h = size[1];

    testWidgets('empty state tidak meluber di ${w.toInt()}x${h.toInt()}', (
      tester,
    ) async {
      tester.view.physicalSize = Size(w * 3.0, h * 3.0);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        localizedTestApp(
          Scaffold(
            body: KhatamEmptyState(
              onCreatePlanPressed: () {},
              onTemplateSelected: (_) {},
            ),
          ),
          theme: QurafyTheme.light,
        ),
      );
      await tester.pumpAndSettle();

      // Tidak ada RenderFlex overflow.
      expect(tester.takeException(), isNull);

      // Hero + CTA utama terlihat.
      expect(find.text('Buat Rencana Khatam'), findsOneWidget);
      expect(find.text('MULAI DARI TEMPLATE'), findsOneWidget);
      // Penghitung mengikuti jumlah template, tidak ditulis tangan.
      expect(
        find.text('${KhatamPlanTemplate.all.length} pilihan'),
        findsOneWidget,
      );

      // Ukur CTA sebelum menggulir — setelah digulir ia keluar viewport.
      final ctaSize = tester.getSize(
        find.ancestor(
          of: find.text('Buat Rencana Khatam'),
          matching: find.byType(InkWell),
        ),
      );
      expect(ctaSize.height, greaterThanOrEqualTo(44.0));

      // Kelima template ada di daftar — gulir karena `ListView` membangun
      // baris secara lazy, jadi yang di bawah lipatan belum ada di tree.
      for (final title in const [
        'Khatam Sebulan',
        'Sebulan Setengah',
        'Tiga Bulan',
        'Setengah Tahun Santai',
        'Satu Tahun Santai',
      ]) {
        await tester.scrollUntilVisible(
          find.text(title),
          120.0,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(title), findsOneWidget);
      }

      // Gulir sampai baris terakhir "cara kerjanya" untuk memastikan seluruh
      // isi terbangun tanpa overflow di lebar ini.
      await tester.dragUntilVisible(
        find.text('Ikuti porsi harian sampai khatam. Bacaanmu tercatat rapi.'),
        find.byType(Scrollable).first,
        const Offset(0, -120),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('memilih template memanggil callback dengan template itu', (
    tester,
  ) async {
    KhatamPlanTemplateSelection? picked;

    await tester.pumpWidget(
      localizedTestApp(
        Scaffold(
          body: KhatamEmptyState(
            onCreatePlanPressed: () {},
            onTemplateSelected: (t) =>
                picked = KhatamPlanTemplateSelection(t.title, t.durationDays),
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Satu Tahun Santai'),
      120.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Satu Tahun Santai'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked!.title, KhatamPlanTemplate.all.last.title);
    expect(picked!.durationDays, 365);
  });

  testWidgets('pull to refresh memanggil callback onRefresh', (tester) async {
    var refreshCount = 0;

    await tester.pumpWidget(
      localizedTestApp(
        Scaffold(
          body: KhatamEmptyState(
            onCreatePlanPressed: () {},
            onTemplateSelected: (_) {},
            onRefresh: () async {
              refreshCount++;
            },
          ),
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();

    await tester.fling(find.byType(ListView), const Offset(0, 320), 1000);
    await tester.pumpAndSettle();

    expect(refreshCount, 1);
  });
}

/// Nilai yang ditangkap dari callback, agar tes tak bergantung pada tipe enum.
class KhatamPlanTemplateSelection {
  final String title;
  final int durationDays;

  const KhatamPlanTemplateSelection(this.title, this.durationDays);
}

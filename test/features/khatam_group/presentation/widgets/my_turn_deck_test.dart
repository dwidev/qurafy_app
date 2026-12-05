import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/my_turn_deck.dart';

import '../../../../support/localized_test_app.dart';

/// Bungkus deck dalam StatefulWidget kecil supaya test bisa mengubah
/// `completedIndex` seperti perubahan state BLoC (rebuild tanpa ganti key).
class _Host extends StatefulWidget {
  const _Host({required this.count, super.key});

  final int count;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int? completed;

  void setCompleted(int? value) => setState(() => completed = value);

  @override
  Widget build(BuildContext context) {
    return localizedTestApp(
      Scaffold(
        body: MyTurnDeck(
          count: widget.count,
          completedIndex: completed,
          itemBuilder: (context, index) =>
              Container(key: ValueKey('card-$index'), height: 120.0),
        ),
      ),
      theme: QurafyTheme.light,
    );
  }
}

/// Indeks kartu depan dibaca dari titik indikator yang aktif.
///
/// Titik aktif dirender **lebar (18 px)**, yang lain 6 px — dibaca dari ukuran
/// ter-render titik itu, bukan dari internal widget.
int _frontViaIndicator(WidgetTester tester) {
  final dots = find.byType(AnimatedContainer);
  final count = dots.evaluate().length;
  for (var i = 0; i < count; i++) {
    final size = tester.getSize(dots.at(i));
    if (size.width > 12.0) return i;
  }
  fail('tak ada titik indikator aktif yang ditemukan');
}

/// Majukan waktu melewati jeda selesai + animasi geser, lalu settle.
Future<void> _settleCompletion(WidgetTester tester) async {
  await tester.pump(); // proses rebuild
  await tester.pump(const Duration(milliseconds: 1000)); // lewati jeda 900ms
  await tester.pumpAndSettle(); // tuntaskan animasi geser
}

void main() {
  group('MyTurnDeck — geser otomatis saat kartu selesai', () {
    testWidgets('kartu depan selesai → ganti ke kartu berikutnya', (
      tester,
    ) async {
      final hostKey = GlobalKey<_HostState>();
      await tester.pumpWidget(_Host(key: hostKey, count: 3));
      await tester.pumpAndSettle();

      expect(_frontViaIndicator(tester), 0);

      // Kartu 0 baru selesai dibaca → deck menggeser halus ke belakang
      // setelah jeda singkat.
      hostKey.currentState!.setCompleted(0);
      await _settleCompletion(tester);

      expect(_frontViaIndicator(tester), 1);
    });

    testWidgets('rebuild tanpa completedIndex → kartu depan tetap', (
      tester,
    ) async {
      final hostKey = GlobalKey<_HostState>();
      await tester.pumpWidget(_Host(key: hostKey, count: 3));
      await tester.pumpAndSettle();

      expect(_frontViaIndicator(tester), 0);

      // Rebuild biasa (mis. simpan sesi sepotong) — completedIndex tetap null.
      hostKey.currentState!.setCompleted(null);
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();

      expect(_frontViaIndicator(tester), 0);
    });

    testWidgets('completedIndex tak berubah → tak ada gerakan ulang', (
      tester,
    ) async {
      final hostKey = GlobalKey<_HostState>();
      await tester.pumpWidget(_Host(key: hostKey, count: 3));
      await tester.pumpAndSettle();

      hostKey.currentState!.setCompleted(0);
      await _settleCompletion(tester);
      expect(_frontViaIndicator(tester), 1);

      // Rebuild lagi dengan id yang sama → kartu depan tetap, tak bergeser lagi.
      hostKey.currentState!.setCompleted(0);
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();
      expect(_frontViaIndicator(tester), 1);
    });
  });
}

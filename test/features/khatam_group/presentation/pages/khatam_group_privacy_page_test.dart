import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/set_group_consent_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/group_privacy/group_privacy_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/detail/khatam_group_privacy_page.dart';

import '../bloc/fakes/fake_khatam_group_repository.dart';

void main() {
  final sl = GetIt.I;

  tearDown(() async {
    await sl.reset();
  });

  /// Daftarkan **hanya** [GroupPrivacyBloc]. Sengaja tanpa `GroupDetailBloc`:
  /// layar ini tak boleh menuntutnya lagi — nilai sakelar awal datang dari rute,
  /// dan penyimpanan lewat use case yang sama dengan Detail.
  void registerPrivacy(FakeKhatamGroupRepository repo) {
    sl.registerFactory<GroupPrivacyBloc>(
      () => GroupPrivacyBloc('grp-1', SetGroupConsentUseCase(repo)),
    );
  }

  Future<void> pump(
    WidgetTester tester, {
    bool visibilityOn = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: KhatamGroupPrivacyPage(
          groupId: 'grp-1',
          visibilityOn: visibilityOn,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'visibilitas dari rute mengisi sakelar — tanpa GroupDetailBloc',
    (tester) async {
      final repo = FakeKhatamGroupRepository();
      registerPrivacy(repo);

      // visibilityOn:true = terlihat → sakelar OFF (tak menyembunyikan).
      await pump(tester, visibilityOn: true);

      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(
        find.text('Saat ini anggota lain bisa melihat progresmu.'),
        findsOneWidget,
      );
      // Tak ada Detail yang dimuat hanya demi satu boolean.
      expect(repo.getDetailCalls, 0);
    },
  );

  testWidgets('visibilitas tersembunyi dari rute → sakelar ON', (tester) async {
    final repo = FakeKhatamGroupRepository();
    registerPrivacy(repo);

    // visibilityOn:false = tersembunyi → sakelar ON, sub-teks jujur.
    await pump(tester, visibilityOn: false);

    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(
      find.text('Anggota lain tidak bisa melihat progresmu.'),
      findsOneWidget,
    );
    expect(repo.getDetailCalls, 0);
  });

  testWidgets('menyalakan sakelar → simpan consent, tanpa Detail', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    registerPrivacy(repo);

    await pump(tester, visibilityOn: true);
    expect(repo.getDetailCalls, 0);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(repo.getDetailCalls, 0);
  });
}

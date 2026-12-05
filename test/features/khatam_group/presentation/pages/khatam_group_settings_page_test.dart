import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/update_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/group_settings/group_settings_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/detail/khatam_group_settings_page.dart';

import '../../../../support/localized_test_app.dart';
import '../bloc/fakes/fake_khatam_group_repository.dart';

void main() {
  final sl = GetIt.I;

  tearDown(() async {
    await sl.reset();
  });

  /// Daftarkan **hanya** [GroupSettingsBloc]. Sengaja tanpa `GroupDetailBloc`:
  /// layar ini tak boleh menuntutnya lagi — nama & tanggal target datang dari
  /// rute, dan penyimpanan lewat use case yang sama dengan Detail.
  void registerSettings(FakeKhatamGroupRepository repo) {
    sl.registerFactory<GroupSettingsBloc>(
      () => GroupSettingsBloc('grp-1', UpdateGroupUseCase(repo)),
    );
  }

  Future<void> pump(
    WidgetTester tester, {
    String? groupName,
    String? targetDate,
  }) async {
    await tester.pumpWidget(
      localizedTestApp(
        KhatamGroupSettingsPage(
          groupId: 'grp-1',
          groupName: groupName,
          targetDate: targetDate,
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nama & tanggal dari rute tampil — tanpa GroupDetailBloc', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    registerSettings(repo);

    await pump(tester, groupName: 'Khatam Keluarga', targetDate: '2026-10-06');

    // Nama dari rute mengisi kolom; tanggalnya terurai & tampil.
    expect(find.widgetWithText(TextField, 'Khatam Keluarga'), findsOneWidget);
    expect(find.text('6 Oktober 2026'), findsOneWidget);
    // Tak ada Detail yang dimuat hanya demi dua field ini.
    expect(repo.getDetailCalls, 0);
  });

  testWidgets('tanpa tanggal dari rute: kartu jatuh ke "Belum ditetapkan"', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    registerSettings(repo);

    await pump(tester, groupName: 'Khatam Keluarga');

    expect(find.text('Belum ditetapkan'), findsOneWidget);
    expect(repo.getDetailCalls, 0);
  });

  testWidgets('ubah nama lalu Simpan → PATCH lewat use case, tanpa Detail', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    repo.updatedGroup = sampleGroup(name: 'Khatam Baru');
    registerSettings(repo);

    await pump(tester, groupName: 'Khatam Keluarga', targetDate: '2026-10-06');

    await tester.enterText(find.byType(TextField), 'Khatam Baru');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Nilai tersimpan dari respons server mengisi ulang kolom; tetap tanpa
    // GET Detail.
    expect(repo.getDetailCalls, 0);
    expect(find.widgetWithText(TextField, 'Khatam Baru'), findsOneWidget);

    // Tunggu toast QfSnackBar menutup sendiri agar timernya tidak menggantung
    // saat test selesai.
    await tester.pump(const Duration(seconds: 3));
  });
}

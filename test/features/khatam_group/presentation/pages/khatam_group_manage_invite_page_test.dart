import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/group_invite_use_cases.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/manage_invite/manage_invite_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/detail/khatam_group_manage_invite_page.dart';

import '../bloc/fakes/fake_khatam_group_repository.dart';

void main() {
  final sl = GetIt.I;

  tearDown(() async {
    await sl.reset();
  });

  /// Daftarkan **hanya** [ManageInviteBloc]. Sengaja tanpa `GroupDetailBloc`:
  /// layar ini tak boleh menuntutnya lagi — nama grup datang dari rute.
  void registerManageInvite(FakeKhatamGroupRepository repo) {
    sl.registerFactory<ManageInviteBloc>(
      () => ManageInviteBloc(
        'grp-1',
        GetGroupInviteUseCase(repo),
        CloseGroupInviteUseCase(repo),
        ReopenGroupInviteUseCase(repo),
      ),
    );
  }

  Future<void> pump(WidgetTester tester, {String? groupName}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: KhatamGroupManageInvitePage(
          groupId: 'grp-1',
          groupName: groupName,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('memakai nama grup dari rute — tanpa GroupDetailBloc', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    registerManageInvite(repo);

    await pump(tester, groupName: 'Khatam Keluarga');

    // Nama dari rute tampil di salinan; tak ada Detail yang dimuat.
    expect(find.textContaining('"Khatam Keluarga"'), findsOneWidget);
    expect(repo.getDetailCalls, 0);
  });

  testWidgets('tanpa nama grup: salinan jatuh ke sebutan netral', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository();
    registerManageInvite(repo);

    await pump(tester);

    expect(find.textContaining('grup ini'), findsOneWidget);
    // Tetap tanpa panggilan Detail meski nama tak tersedia.
    expect(repo.getDetailCalls, 0);
  });
}

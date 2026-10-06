import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/presentation/cubit/group_detail/group_detail_cubit.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_lobby_view.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_member_avatar.dart';

void main() {
  List<KhatamGroupMember> buildMembers(int count) => [
    for (var i = 0; i < count; i++)
      KhatamGroupMember(
        id: 'm-$i',
        name: 'Anggota $i',
        isHost: i == 0,
        hasConsent: true,
        progressPercent: 0,
      ),
  ];

  Future<void> pumpLobby(
    WidgetTester tester,
    List<KhatamGroupMember> members,
  ) async {
    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Grup ruang tunggu (belum dimulai) dengan roster anggota yang tinggal
    // ditampilkan. `load()` memakai `previewMembers`-nya apa adanya.
    final group = KhatamGroup(
      id: 'grp-lobby-test',
      name: 'Khatam Keluarga',
      mode: KhatamGroupMode.estafet,
      targetDate: DateTime.now().add(const Duration(days: 30)),
      memberCount: members.length,
      collectiveProgressPercent: 0,
      isHost: true,
      isStarted: false,
      previewMembers: members,
    );

    final cubit = GroupDetailCubit(group.id, seed: group)..load();

    await tester.pumpWidget(
      MaterialApp(
        theme: QurafyTheme.light,
        home: BlocProvider<GroupDetailCubit>.value(
          value: cubit,
          child: const Scaffold(body: GroupLobbyView()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tumpukan avatar dibatasi 5 dan sisanya jadi badge +N', (
    tester,
  ) async {
    await pumpLobby(tester, buildMembers(10));

    // Tepat 5 avatar tampil di tumpukan kehadiran.
    expect(find.byType(GroupMemberAvatar), findsNWidgets(5));

    // Sisanya (10 - 5) diringkas jadi badge "+5".
    expect(find.text('+5'), findsOneWidget);
    expect(find.text('10 sudah bergabung'), findsOneWidget);
  });

  testWidgets('badge +N tidak muncul bila anggota <= 5', (tester) async {
    await pumpLobby(tester, buildMembers(5));

    expect(find.byType(GroupMemberAvatar), findsNWidgets(5));
    expect(find.textContaining('+'), findsNothing);
    expect(find.text('5 sudah bergabung'), findsOneWidget);
  });
}

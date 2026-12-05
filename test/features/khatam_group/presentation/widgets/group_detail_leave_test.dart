import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/services/relay_slot_take_notifier.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/delete_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_detail_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/restore_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/set_group_consent_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/start_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/regenerate_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/take_relay_slot_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/update_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_changed_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/group_detail/group_detail_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/detail/group_detail_view_page.dart';

import '../../../../support/localized_test_app.dart';
import '../bloc/fakes/fake_khatam_group_repository.dart';

GroupDetailBloc _buildBloc(FakeKhatamGroupRepository repo) => GroupDetailBloc(
  'grp-1',
  GetGroupDetailUseCase(repo),
  GetGroupRelaySlotsUseCase(repo),
  StartGroupUseCase(repo),
  TakeRelaySlotUseCase(repo),
  RegenerateGroupRelaySlotsUseCase(repo),
  UpdateGroupUseCase(repo),
  SetGroupConsentUseCase(repo),
  RestoreGroupUseCase(repo),
  DeleteGroupUseCase(repo),
  RelaySlotTakeNotifier(),
  WatchGroupSessionCreatedUseCase(repo),
  WatchGroupChangedUseCase(repo),
);

Widget _wrap(GroupDetailBloc bloc, {required VoidCallback onLeaveGroup}) {
  return localizedTestApp(
    BlocProvider<GroupDetailBloc>.value(
      value: bloc,
      child: Scaffold(body: GroupDetailView(onLeaveGroup: onLeaveGroup)),
    ),
    theme: QurafyTheme.light,
  );
}

Future<GroupDetailBloc> _pump(
  WidgetTester tester,
  FakeKhatamGroupRepository repo, {
  required VoidCallback onLeaveGroup,
}) async {
  final bloc = _buildBloc(repo);
  addTearDown(bloc.close);
  await tester.pumpWidget(_wrap(bloc, onLeaveGroup: onLeaveGroup));
  bloc.add(const LoadGroupDetail());
  await tester.pumpAndSettle();
  return bloc;
}

void main() {
  // Host satu-satunya pemilik grup. Bila ia keluar diam-diam, anggota lain
  // kehilangan host — jadi host **tidak** diberi gerbang "Keluar grup". Jalan
  // keluarnya adalah "Hapus permanen grup".
  testWidgets('host TIDAK melihat opsi "Keluar grup"', (tester) async {
    final repo = FakeKhatamGroupRepository()
      ..detail = GroupDetail(
        group: sampleGroup(isHost: true, isStarted: true),
        members: const [sampleMember],
        relaySlots: const [],
        openRelayCount: 0,
      );

    await _pump(tester, repo, onLeaveGroup: () {});

    await tester.dragUntilVisible(
      find.text('Menghapus grup untuk semua anggota'),
      find.byType(Scrollable).first,
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    expect(find.text('Keluar grup'), findsNothing);
    // Zona bahaya host tetap ada sebagai jalan keluar.
    expect(find.text('Menghapus grup untuk semua anggota'), findsOneWidget);
  });

  testWidgets('anggota biasa melihat opsi "Keluar grup" & bisa memicunya', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..detail = GroupDetail(
        group: sampleGroup(isHost: false, isStarted: true),
        members: const [sampleMember],
        relaySlots: const [],
        openRelayCount: 0,
      );

    var leaveCalls = 0;
    await _pump(tester, repo, onLeaveGroup: () => leaveCalls++);

    await tester.dragUntilVisible(
      find.text('Keluar grup'),
      find.byType(Scrollable).first,
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    expect(find.text('Keluar grup'), findsOneWidget);
    // Anggota biasa tak melihat zona bahaya host.
    expect(find.text('Menghapus grup untuk semua anggota'), findsNothing);
  });
}

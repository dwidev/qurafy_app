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

Widget _wrap(GroupDetailBloc bloc, {required VoidCallback onGroupRemoved}) {
  return MaterialApp(
    theme: QurafyTheme.light,
    home: BlocProvider<GroupDetailBloc>.value(
      value: bloc,
      child: Scaffold(
        body: GroupDetailView(
          groupId: 'grp-1',
          provideCubit: false,
          onGroupRemoved: onGroupRemoved,
        ),
      ),
    ),
  );
}

void main() {
  // Host menghapus grup permanen; penampung harus diberi tahu lewat
  // `onGroupRemoved` supaya bisa kembali ke keadaan "belum punya grup" —
  // bukan sekadar `pop()` yang tak berefek saat view tertanam di tab.
  testWidgets('onGroupRemoved dipanggil setelah host menghapus grup', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..detail = GroupDetail(
        group: sampleGroup(isHost: true, isStarted: true),
        members: const [sampleMember],
        relaySlots: const [],
        openRelayCount: 0,
      );
    final bloc = _buildBloc(repo);
    addTearDown(bloc.close);

    var deletedCallbacks = 0;
    await tester.pumpWidget(
      _wrap(bloc, onGroupRemoved: () => deletedCallbacks++),
    );

    // Muat detail lalu hapus grup.
    bloc.add(const LoadGroupDetail());
    await tester.pumpAndSettle();
    expect(deletedCallbacks, 0);

    bloc.add(const DeleteGroup());
    await tester.pumpAndSettle();

    expect(repo.deleteGroupCalled, isTrue);
    expect(
      deletedCallbacks,
      1,
      reason: 'penampung harus diminta kembali ke keadaan tanpa grup',
    );
    expect(find.text('Grup dihapus permanen.'), findsOneWidget);

    // Tunggu toast QfSnackBar menutup sendiri agar timernya tidak menggantung
    // saat test selesai.
    await tester.pump(const Duration(seconds: 3));
  });

  // Penghapusan yang gagal tidak boleh menavigasi penampung keluar.
  testWidgets('onGroupRemoved tidak dipanggil saat hapus gagal', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..detail = GroupDetail(
        group: sampleGroup(isHost: true, isStarted: true),
        members: const [sampleMember],
        relaySlots: const [],
        openRelayCount: 0,
      )
      ..deleteGroupError = Exception('boom');
    final bloc = _buildBloc(repo);
    addTearDown(bloc.close);

    var deletedCallbacks = 0;
    await tester.pumpWidget(
      _wrap(bloc, onGroupRemoved: () => deletedCallbacks++),
    );

    bloc.add(const LoadGroupDetail());
    await tester.pumpAndSettle();

    bloc.add(const DeleteGroup());
    await tester.pumpAndSettle();

    expect(repo.deleteGroupCalled, isTrue);
    expect(deletedCallbacks, 0);
  });
}

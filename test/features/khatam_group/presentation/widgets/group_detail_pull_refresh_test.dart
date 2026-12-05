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

void main() {
  Future<GroupDetailBloc> pump(
    WidgetTester tester,
    FakeKhatamGroupRepository repo,
  ) async {
    final bloc = _buildBloc(repo);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      localizedTestApp(
        BlocProvider<GroupDetailBloc>.value(
          value: bloc,
          child: const Scaffold(body: GroupDetailView()),
        ),
        theme: QurafyTheme.light,
      ),
    );
    bloc.add(const LoadGroupDetail());
    await tester.pumpAndSettle();
    return bloc;
  }

  testWidgets('tarik ke bawah → muat ulang Detail (GET /groups/{id})', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..detail = GroupDetail(
        group: sampleGroup(isStarted: true),
        members: const [sampleMember],
        relaySlots: const [],
        openRelayCount: 0,
      );
    await pump(tester, repo);
    final before = repo.getDetailCalls;

    // Tarik cukup jauh untuk memicu RefreshIndicator.
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 320),
      1000,
    );
    await tester.pumpAndSettle();

    // Segarkan meminta satu pemuatan ulang Detail lagi.
    expect(repo.getDetailCalls, greaterThan(before));
  });

  testWidgets('tarik ke bawah saat isi pendek tetap memicu segarkan', (
    tester,
  ) async {
    // Grup baru: tak ada giliran, isi pendek — tanpa `AlwaysScrollableScrollPhysics`
    // tarikan takkan memicu apa pun.
    final repo = FakeKhatamGroupRepository()
      ..detail = GroupDetail(
        group: sampleGroup(isStarted: false),
        members: const [sampleMember],
        relaySlots: const [],
        openRelayCount: 0,
      );
    await pump(tester, repo);
    final before = repo.getDetailCalls;

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 320),
      1000,
    );
    await tester.pumpAndSettle();

    expect(repo.getDetailCalls, greaterThan(before));
  });
}

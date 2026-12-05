import '../../../../support/localized_test_app.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_archive_summary.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/create_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_my_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/group_history_use_cases.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/group_invitation_use_cases.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_detail_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/delete_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/group_invite_use_cases.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/regenerate_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/restore_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/set_group_consent_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/start_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/take_relay_slot_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/update_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_changed_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/services/relay_slot_take_notifier.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/group_detail/group_detail_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/manage_invite/manage_invite_bloc.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/join_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/leave_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/history/group_history_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/invitations/group_invitations_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/my_group/my_group_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/khatam_group_home_page.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';

import '../../../khatam/presentation/bloc/fakes/fake_subscription_repository.dart';
import '../../../subscription/helpers/entitlement_test_helpers.dart';
import '../bloc/fakes/fake_khatam_group_repository.dart';

/// Layar pembuka tab "Bareng" — keadaan pengguna belum punya grup.
///
/// Fokus test di sini adalah *perilaku dan isi*, bukan rupa: teks yang dibaca
/// pengguna tetap ada, ketiga jalan masuk (buat / kode / QR) tetap hidup, dan
/// riwayat tetap muncul. Penyeragaman visual (label sentence case, tombol
/// memakai widget core) tidak boleh diam-diam menghilangkan salah satunya.
void main() {
  final sl = GetIt.I;

  setUpAll(() {
    registerFallbackValue(NoParams());
  });

  tearDown(() async {
    await sl.reset();
  });

  void register(FakeKhatamGroupRepository repo) {
    sl.registerFactory<MyGroupBloc>(
      () => MyGroupBloc(
        GetMyGroupUseCase(repo),
        CreateGroupUseCase(repo),
        JoinGroupUseCase(repo),
        LeaveGroupUseCase(repo),
      ),
    );
    sl.registerFactory<GroupInvitationsBloc>(
      () => GroupInvitationsBloc(
        GetMyInvitationsUseCase(repo),
        AcceptGroupInvitationUseCase(repo),
        RejectGroupInvitationUseCase(repo),
      ),
    );
    sl.registerFactory<GroupHistoryBloc>(
      () => GroupHistoryBloc(GetGroupHistoryUseCase(repo)),
    );
  }

  /// Blok yang dibaca `KhatamGroupStage` saat tab menampilkan grup (bukan
  /// layar pembuka) — grup belum dimulai agar cukup lobby, tanpa detail penuh.
  void registerGroupStage(FakeKhatamGroupRepository repo) {
    sl.registerFactoryParam<GroupDetailBloc, String, void>(
      (groupId, _) => GroupDetailBloc(
        groupId,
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
      ),
    );
    sl.registerFactoryParam<ManageInviteBloc, String, void>(
      (groupId, _) => ManageInviteBloc(
        groupId,
        GetGroupInviteUseCase(repo),
        CloseGroupInviteUseCase(repo),
        ReopenGroupInviteUseCase(repo),
      ),
    );
  }

  /// Satu entri riwayat agar seksi "Riwayat grup" muncul.
  KhatamGroupArchiveSummary archiveSummary() => KhatamGroupArchiveSummary(
    group: sampleGroup(isStarted: true),
    status: KhatamGroupArchiveStatus.completed,
    portionsDone: 30,
    portionsTotal: 30,
    memberCount: 2,
  );

  /// Layar ini dibuka sebagai isi tab, jadi dibungkus `MaterialApp` biasa.
  /// `QfProFeatureWrapper` (CTA "Buat grup baru") membaca `EntitlementCubit`,
  /// yang di aplikasi asli disediakan di atas router — di sini disediakan
  /// manual, mengikuti pola test lain.
  Future<void> pump(WidgetTester tester) async {
    final entitlements = buildEntitlementCubit(FakeSubscriptionRepository());
    await tester.pumpWidget(
      localizedTestApp(
        BlocProvider<EntitlementCubit>.value(
          value: entitlements,
          child: const KhatamGroupHomePage(),
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Menggulir isi layar sampai [finder] terlihat.
  ///
  /// Layar ini `ListView` yang panjang (hero gelap + dua cara membaca + gabung
  /// + riwayat), jadi sebagian isi belum dibangun saat layar baru terbuka.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 220.0);
    await tester.pumpAndSettle();
  }

  testWidgets('kedua cara membaca tetap dijelaskan', (tester) async {
    register(FakeKhatamGroupRepository());
    await pump(tester);

    // Label bagian kini sentence case; isinya tidak berubah.
    expect(find.text('Dua cara membaca'), findsOneWidget);

    // Dua mode tetap terdaftar sebagai baris yang bisa dibuka.
    expect(find.text(KhatamGroupMode.estafet.label), findsOneWidget);
    expect(find.text(KhatamGroupMode.bersama.label), findsOneWidget);
  });

  testWidgets('tiga jalan masuk masih bisa diketuk', (tester) async {
    register(FakeKhatamGroupRepository());
    await pump(tester);

    expect(find.text('Buat grup baru'), findsOneWidget);

    await scrollTo(tester, find.text('Scan QR'));
    expect(find.text('Punya undangan?'), findsOneWidget);
    expect(find.text('Masukkan kode'), findsOneWidget);
    expect(find.text('Scan QR'), findsOneWidget);
  });

  testWidgets('riwayat grup tampil beserta jumlahnya', (tester) async {
    final repo = FakeKhatamGroupRepository();
    repo.history = [archiveSummary()];
    register(repo);
    await pump(tester);

    await scrollTo(tester, find.text('1 grup'));
    expect(find.text('Riwayat grup'), findsOneWidget);
    expect(find.text('1 grup'), findsOneWidget);
  });

  testWidgets('tanpa riwayat, seksi riwayat tidak menyisakan ruang', (
    tester,
  ) async {
    register(FakeKhatamGroupRepository());
    await pump(tester);

    // `_HistorySection` mengembalikan `SizedBox.shrink()` saat kosong.
    expect(find.text('Riwayat grup'), findsNothing);
    expect(find.text('Lihat semua riwayat'), findsNothing);
  });

  testWidgets(
    'pull to refresh di empty state memuat ulang grup, undangan, dan riwayat serta menutup indikator segera tanpa menggantung',
    (tester) async {
      final repo = FakeKhatamGroupRepository();
      register(repo);
      await pump(tester);

      final myGroupBefore = repo.getMyGroupCalls;
      final invitationsBefore = repo.getInvitationsCalls;
      final historyBefore = repo.getHistoryCalls;

      final indicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );

      // Pastikan Future onRefresh selesai segera tanpa menunggu timeout detik,
      // walau ketiga BLoC sama-sama mengembalikan state kosong yang identik.
      var completed = false;
      unawaited(indicator.onRefresh().then((_) => completed = true));
      await tester.pump();
      expect(completed, isTrue);

      await tester.fling(find.byType(ListView), const Offset(0, 320), 1000);
      await tester.pumpAndSettle();

      expect(repo.getMyGroupCalls, greaterThan(myGroupBefore));
      expect(repo.getInvitationsCalls, greaterThan(invitationsBefore));
      expect(repo.getHistoryCalls, greaterThan(historyBefore));
    },
  );

  /// Toast "porsi dihitung ulang" dari `MyGroupLoaded.message`.
  const portionsToast = 'Pembagian porsi diperbarui.';

  testWidgets('join dengan porsi dihitung ulang → toast sekali', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..joinResult = JoinGroupResult(
        group: sampleGroup(isStarted: false),
        portionsRecalculated: true,
      );
    register(repo);
    registerGroupStage(repo);
    await pump(tester);

    final bloc = BlocProvider.of<MyGroupBloc>(
      tester.element(find.text('Buat grup baru')),
    );
    bloc.add(const JoinGroupEvent(code: 'A2B3C4'));
    await tester.pumpAndSettle();

    expect(find.text(portionsToast), findsOneWidget);
    // Listener langsung mengirim clear → pesan tidak menetap di state.
    expect((bloc.state as MyGroupLoaded).message, isNull);

    // Setelah toast habis, rebuild/muat ulang tidak memunculkannya lagi.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text(portionsToast), findsNothing);

    repo.myGroup = sampleGroup(isStarted: false);
    bloc.add(const RefreshMyGroup());
    await tester.pumpAndSettle();
    expect(find.text(portionsToast), findsNothing);
    expect((bloc.state as MyGroupLoaded).message, isNull);
  });

  testWidgets('gabung lewat kode di layar pembuka → toast porsi muncul', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..joinResult = JoinGroupResult(
        group: sampleGroup(isStarted: false),
        portionsRecalculated: true,
      );
    register(repo);
    registerGroupStage(repo);
    await pump(tester);

    await scrollTo(tester, find.text('Masukkan kode'));
    await tester.tap(find.text('Masukkan kode'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'A2B3C4');
    await tester.pumpAndSettle();

    expect(find.text(portionsToast), findsOneWidget);
  });

  testWidgets('join tanpa hitung ulang → tanpa toast porsi', (tester) async {
    final repo = FakeKhatamGroupRepository()
      ..joinResult = JoinGroupResult(
        group: sampleGroup(isStarted: false),
        portionsRecalculated: false,
      );
    register(repo);
    registerGroupStage(repo);
    await pump(tester);

    final bloc = BlocProvider.of<MyGroupBloc>(
      tester.element(find.text('Buat grup baru')),
    );
    bloc.add(const JoinGroupEvent(code: 'A2B3C4'));
    await tester.pumpAndSettle();

    expect(find.text(portionsToast), findsNothing);
    expect((bloc.state as MyGroupLoaded).message, isNull);
  });

  testWidgets('grup yang sudah ada (state dipulihkan) → tanpa toast porsi', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..myGroup = sampleGroup(isStarted: false);
    register(repo);
    registerGroupStage(repo);
    await pump(tester);

    expect(find.text(portionsToast), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text(portionsToast), findsNothing);
  });
}

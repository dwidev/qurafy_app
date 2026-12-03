import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_invite.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/services/relay_slot_take_notifier.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/delete_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_detail_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/group_invite_use_cases.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/restore_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/set_group_consent_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/start_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/regenerate_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/take_relay_slot_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/update_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_changed_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/group_detail/group_detail_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/manage_invite/manage_invite_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_lobby_view.dart';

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

const _host = KhatamGroupMember(
  id: 'm-1',
  name: 'Fahmi',
  isHost: true,
  isMe: true,
  hasConsent: true,
);

const _ready = KhatamGroupMember(
  id: 'm-2',
  name: 'Sari',
  isHost: false,
  hasConsent: true,
);

const _pending = KhatamGroupMember(
  id: 'm-3',
  name: 'Budi',
  isHost: false,
  hasConsent: true,
  membershipStatus: GroupMemberStatus.pending,
);

/// Anggota biasa (bukan host) yang sedang melihat lobby — dirinya sendiri.
const _meReady = KhatamGroupMember(
  id: 'm-2',
  name: 'Sari',
  isHost: false,
  isMe: true,
  hasConsent: true,
);

/// Pump ruang tunggu untuk sekumpulan anggota, lalu tunggu state stabil.
///
/// [settle] `false` untuk sisi anggota, yang punya denyut "menunggu" abadi —
/// `pumpAndSettle` akan timeout di sana.
Future<GroupDetailBloc> _pumpLobby(
  WidgetTester tester,
  List<KhatamGroupMember> members, {
  bool isHost = true,
  bool settle = true,
  DateTime? startDate,
  TargetPlatform platform = TargetPlatform.android,
  VoidCallback? onGroupRemoved,
  void Function(FakeKhatamGroupRepository repo)? configure,
}) async {
  final repo = FakeKhatamGroupRepository()
    ..detail = GroupDetail(
      // Belum dimulai → tahap ruang tunggu.
      group: sampleGroup(
        isStarted: false,
        isHost: isHost,
        startDate: startDate,
      ),
      members: members,
      relaySlots: const [],
      openRelayCount: 0,
    );
  configure?.call(repo);
  final bloc = _buildBloc(repo)..add(const LoadGroupDetail());

  // Kartu undangan host membaca ManageInviteBloc dari GetIt.
  GetIt.I.registerFactory<ManageInviteBloc>(
    () => ManageInviteBloc(
      'grp-1',
      GetGroupInviteUseCase(repo),
      CloseGroupInviteUseCase(repo),
      ReopenGroupInviteUseCase(repo),
    ),
  );

  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,

      theme: QurafyTheme.light.copyWith(platform: platform),
      home: BlocProvider<GroupDetailBloc>.value(
        value: bloc,
        child: Scaffold(
          body: GroupLobbyView(
            groupId: 'grp-1',
            onGroupRemoved: onGroupRemoved,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // Beri waktu state async selesai tanpa menunggu animasi denyut berhenti.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
  return bloc;
}

void main() {
  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('host melihat daftar kesiapan, bukan sekadar jumlah bergabung', (
    tester,
  ) async {
    await _pumpLobby(tester, const [_host, _ready, _pending]);

    expect(find.text('Kesiapan anggota'), findsOneWidget);
    // Baris lama yang digantikan tak boleh muncul lagi.
    expect(find.textContaining('sudah bergabung'), findsNothing);
  });

  testWidgets('menandai tiap anggota: Siap vs Menunggu', (tester) async {
    await _pumpLobby(tester, const [_host, _ready, _pending]);

    // Nama tiap anggota muncul di deret lingkaran.
    expect(find.text('Fahmi'), findsOneWidget);
    expect(find.text('Sari'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);

    // Status dibedakan oleh lencana pada avatar: centang (siap) vs jam (tunggu).
    // Host + Sari siap → centang; Budi menunggu → jam.
    expect(
      find.descendant(
        of: find.byKey(const Key('readiness.badge.m-1')),
        matching: find.byIcon(LucideIcons.check),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('readiness.badge.m-3')),
        matching: find.byIcon(LucideIcons.clock),
      ),
      findsOneWidget,
    );

    // Ringkasan angka tetap di kepala kartu.
    expect(find.text('2 siap'), findsOneWidget);
    expect(find.text('1 menunggu'), findsOneWidget);
  });

  testWidgets('anggota menunggu dicatat di dekat tombol Start', (tester) async {
    await _pumpLobby(tester, const [_host, _ready, _pending]);

    // Blok Start ada di ujung daftar — gulir agar ikut dibangun.
    await tester.dragUntilVisible(
      find.text('Mulai grup sekarang'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('1 anggota belum konfirmasi'), findsOneWidget);
    // Tombol tetap aktif (belum dikunci).
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Mulai grup sekarang'),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('tanpa pending: catatan Start kembali netral', (tester) async {
    await _pumpLobby(tester, const [_host, _ready]);

    expect(find.text('Menunggu'), findsNothing);
    expect(find.textContaining('belum konfirmasi'), findsNothing);
  });

  testWidgets('host sendirian: tombol Start terkunci + catatan syarat', (
    tester,
  ) async {
    // Hanya host (isMe) yang ACC — belum ada anggota lain.
    await _pumpLobby(tester, const [_host]);

    await tester.dragUntilVisible(
      find.text('Mulai grup sekarang'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Mulai grup sekarang'),
    );
    expect(button.onPressed, isNull, reason: 'Tombol harus terkunci');
    expect(find.text('Butuh 1 anggota lagi'), findsOneWidget);
  });

  testWidgets('satu anggota lain ACC: tombol Start aktif', (tester) async {
    await _pumpLobby(tester, const [_host, _ready]);

    await tester.dragUntilVisible(
      find.text('Mulai grup sekarang'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Mulai grup sekarang'),
    );
    expect(button.onPressed, isNotNull);
    expect(find.text('Butuh 1 anggota lagi'), findsNothing);
  });

  testWidgets('anggota biasa hanya melihat yang sudah ACC (tanpa pending)', (
    tester,
  ) async {
    // Sari (non-host, isMe) melihat dirinya + host yang sudah ACC; Budi yang
    // masih pending harus tersembunyi.
    await _pumpLobby(
      tester,
      const [_host, _meReady, _pending],
      isHost: false,
      settle: false,
    );

    expect(find.text('Sari'), findsOneWidget);
    expect(find.text('Fahmi'), findsOneWidget);
    expect(find.text('Budi'), findsNothing);
    expect(find.text('2 orang sudah di sini'), findsOneWidget);
  });

  testWidgets('ikon refresh ada di app bar dan memuat ulang detail', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..detail = GroupDetail(
        group: sampleGroup(isStarted: false),
        members: const [_host, _ready],
        relaySlots: const [],
        openRelayCount: 0,
      );
    final bloc = _buildBloc(repo)..add(const LoadGroupDetail());

    GetIt.I.registerFactory<ManageInviteBloc>(
      () => ManageInviteBloc(
        'grp-1',
        GetGroupInviteUseCase(repo),
        CloseGroupInviteUseCase(repo),
        ReopenGroupInviteUseCase(repo),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: BlocProvider<GroupDetailBloc>.value(
          value: bloc,
          child: const Scaffold(body: GroupLobbyView(groupId: 'grp-1')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(LucideIcons.refreshCw), findsOneWidget);
    final callsBefore = repo.getDetailCalls;
    await tester.tap(find.byIcon(LucideIcons.refreshCw));
    await tester.pumpAndSettle();
    expect(repo.getDetailCalls, greaterThan(callsBefore));
  });

  testWidgets('isActive:false mematikan kartu undangan walau belum ditutup', (
    tester,
  ) async {
    // Server bilang undangan tak bisa dipakai (mis. window 7 hari lewat atau
    // grup selesai) meski host belum menekan "Stop undangan".
    await _pumpLobby(
      tester,
      const [_host, _ready],
      configure: (repo) => repo.invite = const GroupInvite(
        code: 'QRF-8K2M',
        inviteLink: 'https://qurafy.site/join/QRF-8K2M',
        isClosed: false,
        isActive: false,
      ),
    );

    // Label menunjukkan sebab netral (kedaluwarsa), bukan "ditutup".
    expect(find.text('Undangan kedaluwarsa'), findsOneWidget);
    // Ikon perbesar QR (jalur ke aksi salin/berbagi) dilumpuhkan.
    expect(find.byIcon(LucideIcons.maximize2), findsNothing);
  });

  testWidgets('isActive:true menyalakan aksi berbagi undangan', (tester) async {
    await _pumpLobby(
      tester,
      const [_host, _ready],
      configure: (repo) => repo.invite = const GroupInvite(
        code: 'QRF-8K2M',
        inviteLink: 'https://qurafy.site/join/QRF-8K2M',
        isClosed: false,
        isActive: true,
      ),
    );

    expect(find.byIcon(LucideIcons.maximize2), findsOneWidget);
    expect(find.text('Undangan kedaluwarsa'), findsNothing);
    expect(find.text('Undangan ditutup'), findsNothing);
  });

  testWidgets('grup berjadwal: tampil kartu "Mulai otomatis" + tombol '
      '"Mulai sekarang juga" (bukan tombol Start biasa)', (tester) async {
    // Jadwal beberapa hari ke depan → grup terkunci jadwal (§3.20.5).
    final future = DateTime.now().add(const Duration(days: 5));
    await _pumpLobby(tester, const [_host, _ready], startDate: future);

    await tester.dragUntilVisible(
      find.text('Mulai otomatis'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mulai otomatis'), findsOneWidget);
    // Tombol Start biasa tak muncul; diganti jalan keluar "Mulai sekarang juga".
    expect(find.text('Mulai grup sekarang'), findsNothing);
    expect(find.text('Mulai sekarang juga'), findsOneWidget);
  });

  testWidgets('grup berjadwal: "Mulai sekarang juga" mengirim startNow', (
    tester,
  ) async {
    final future = DateTime.now().add(const Duration(days: 5));
    late FakeKhatamGroupRepository repo;
    await _pumpLobby(
      tester,
      const [_host, _ready],
      startDate: future,
      configure: (r) => repo = r,
    );

    await tester.dragUntilVisible(
      find.text('Mulai sekarang juga'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mulai sekarang juga'));
    await tester.pumpAndSettle();

    // `startNow:true` membuka kunci jadwal (§3.20.5); `force` tidak dipakai.
    expect(repo.lastStartNow, isTrue);
    expect(repo.lastStartForce, isFalse);
  });

  testWidgets('grup berjadwal: startNow menembus lock — grup mulai', (
    tester,
  ) async {
    final future = DateTime.now().add(const Duration(days: 5));
    late FakeKhatamGroupRepository repo;
    await _pumpLobby(
      tester,
      const [_host, _ready],
      startDate: future,
      configure: (r) {
        repo = r;
        // Server menolak start biasa dengan `409 GROUP_START_LOCKED`, tapi
        // `startNow:true` membuka kunci (§3.20.5) → fake meloloskannya.
        r.startForceError = const ServerException(
          message: 'group is scheduled and locked',
          code: 'GROUP_START_LOCKED',
        );
      },
    );

    await tester.dragUntilVisible(
      find.text('Mulai sekarang juga'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mulai sekarang juga'));
    await tester.pumpAndSettle();

    // Lock terlewati: tak ada catatan "Masih menunggu jadwal".
    expect(repo.lastStartNow, isTrue);
    expect(find.text('Masih menunggu jadwal'), findsNothing);
  });

  testWidgets('grup berjadwal: sisi anggota menampilkan tanggal mulai, bukan '
      '"menunggu host"', (tester) async {
    final future = DateTime.now().add(const Duration(days: 5));
    await _pumpLobby(
      tester,
      const [_host, _meReady],
      isHost: false,
      settle: false,
      startDate: future,
    );

    expect(find.textContaining('Grup mulai'), findsOneWidget);
    expect(find.text('Menunggu host memulai grup'), findsNothing);
  });

  testWidgets('host melihat tombol Batalkan grup di lobby', (tester) async {
    await _pumpLobby(tester, const [_host, _ready]);

    // Ikon refresh ada di kepala lobby.
    expect(find.byIcon(LucideIcons.refreshCw), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Batalkan grup'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    expect(find.text('Batalkan grup'), findsOneWidget);
  });

  testWidgets('anggota biasa tidak melihat tombol Batalkan grup', (
    tester,
  ) async {
    await _pumpLobby(
      tester,
      const [_host, _meReady],
      isHost: false,
      settle: false,
    );

    expect(find.text('Batalkan grup'), findsNothing);
  });

  testWidgets('Batalkan grup: dialog ringan lalu hit delete + onGroupRemoved', (
    tester,
  ) async {
    late FakeKhatamGroupRepository repo;
    var deletedCallbacks = 0;
    await _pumpLobby(
      tester,
      const [_host, _ready],
      configure: (r) => repo = r,
      onGroupRemoved: () => deletedCallbacks++,
    );

    await tester.dragUntilVisible(
      find.text('Batalkan grup'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batalkan grup'));
    await tester.pumpAndSettle();

    // Dialog konfirmasi ringan muncul (cukup tombol, tanpa ketik kata kunci).
    expect(find.text('Batalkan grup?'), findsOneWidget);

    // Konfirmasi lewat tombol di dialog (yang terakhir).
    await tester.tap(find.text('Batalkan grup').last);
    await tester.pumpAndSettle();

    expect(repo.deleteGroupCalled, isTrue);
    expect(repo.lastDeleteGroupId, 'grp-1');
    expect(deletedCallbacks, 1);
  });

  testWidgets('Batalkan grup: batal di dialog → tak menghapus', (tester) async {
    late FakeKhatamGroupRepository repo;
    await _pumpLobby(tester, const [_host, _ready], configure: (r) => repo = r);

    await tester.dragUntilVisible(
      find.text('Batalkan grup'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batalkan grup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(repo.deleteGroupCalled, isFalse);
  });

  testWidgets('Batalkan grup (iOS): pakai Cupertino action sheet native', (
    tester,
  ) async {
    late FakeKhatamGroupRepository repo;
    await _pumpLobby(
      tester,
      const [_host, _ready],
      platform: TargetPlatform.iOS,
      configure: (r) => repo = r,
    );

    await tester.dragUntilVisible(
      find.text('Batalkan grup'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batalkan grup'));
    await tester.pumpAndSettle();

    // Native iOS: sheet Cupertino, bukan AlertDialog Material.
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    // Aksi destruktif: tombol confirm ditandai merah (§ native).
    final confirm = tester.widget<CupertinoActionSheetAction>(
      find.widgetWithText(CupertinoActionSheetAction, 'Batalkan grup'),
    );
    expect(confirm.isDestructiveAction, isTrue);

    // Konfirmasi → tetap menghapus.
    await tester.tap(
      find.widgetWithText(CupertinoActionSheetAction, 'Batalkan grup'),
    );
    await tester.pumpAndSettle();
    expect(repo.deleteGroupCalled, isTrue);
  });

  testWidgets('Batalkan grup (Android): pakai AlertDialog Material', (
    tester,
  ) async {
    await _pumpLobby(tester, const [_host, _ready]);

    await tester.dragUntilVisible(
      find.text('Batalkan grup'),
      find.byType(CustomScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batalkan grup'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(CupertinoActionSheet), findsNothing);
  });
}

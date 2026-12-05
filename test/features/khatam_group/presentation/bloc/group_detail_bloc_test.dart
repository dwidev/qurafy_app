import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_session_created_result.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_reading_session.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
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
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam_group/presentation/l10n/khatam_group_labels.dart';

import 'fakes/fake_khatam_group_repository.dart';

GroupDetailBloc buildBloc(
  FakeKhatamGroupRepository repo, {
  String groupId = 'grp-1',
  RelaySlotTakeNotifier? notifier,
}) => GroupDetailBloc(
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
  notifier ?? RelaySlotTakeNotifier(),
  WatchGroupSessionCreatedUseCase(repo),
  WatchGroupChangedUseCase(repo),
);

void main() {
  group('GroupDetailBloc', () {
    test('load → memuat group, members, relaySlots, openRelaySlots', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: [sampleSlot()],
          openRelayCount: 1,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>()
              .having((s) => s.isLoading, 'loading', false)
              .having((s) => s.group?.id, 'grup', 'grp-1')
              .having((s) => s.members.length, 'anggota', 1)
              .having((s) => s.openRelayCount, 'openRelayCount', 1),
        ),
      );

      await bloc.close();
    });

    test('load → mengisi mySlot (§3.20.3)', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: [sampleSlot()],
          mySlot: sampleSlot(id: 'my-slot'),
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.mySlot?.id,
            'mySlot',
            'my-slot',
          ),
        ),
      );

      await bloc.close();
    });

    test('load tanpa mySlot → mySlot null & dibersihkan', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          // mySlot absen → null.
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having((s) => s.mySlot, 'mySlot', isNull),
        ),
      );

      await bloc.close();
    });

    test('load → mySlots dari server diteruskan apa adanya', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          // Server mengirim array lengkap; state memakai ini langsung.
          mySlots: [
            sampleSlot(id: 'mine-0'),
            sampleSlot(id: 'mine-1'),
          ],
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.mySlots.map((slot) => slot.id).toList(),
            'mySlots',
            ['mine-0', 'mine-1'],
          ),
        ),
      );

      await bloc.close();
    });

    test('load → visibilityOn mengikuti hasConsent pemanggil (true)', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          // Anggota "aku" dengan consent terlihat (bawaan §3.20.0).
          members: const [
            KhatamGroupMember(
              id: 'm-1',
              name: 'Kamu',
              isHost: true,
              isMe: true,
              hasConsent: true,
              progressPercent: 46,
            ),
          ],
          relaySlots: const [],
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();

      expect(bloc.state.visibilityOn, isTrue);

      await bloc.close();
    });

    test(
      'load → visibilityOn mengikuti hasConsent pemanggil (false)',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            // Pemanggil menyembunyikan progresnya → sakelar harus mati.
            members: const [
              KhatamGroupMember(
                id: 'm-1',
                name: 'Kamu',
                isHost: true,
                isMe: true,
                hasConsent: false,
                progressPercent: null,
              ),
            ],
            relaySlots: const [],
            openRelayCount: 0,
          );
        final bloc = buildBloc(repo);

        bloc.add(const LoadGroupDetail());
        await _settle();

        expect(bloc.state.visibilityOn, isFalse);

        await bloc.close();
      },
    );

    test('take relay sukses → porsi hari ini masuk mySlots, tanpa GET Detail ulang', () async {
      final repo = FakeKhatamGroupRepository()
        ..takeSlotResult = sampleSlot(id: 'slot-9', date: DateTime.now());
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();
      final detailCalls = repo.getDetailCalls;

      bloc.add(const TakeRelaySlotEvent('slot-9'));
      await _settle();

      expect(repo.takeSlotCalls, 1);
      expect(bloc.state.message, KhatamGroupMessage.slotTaken);
      expect(
        bloc.state.mySlots.map((s) => s.id).toList(),
        contains('slot-9'),
        reason: 'giliran hari ini langsung masuk tumpukan "Giliranku"',
      );
      expect(
        bloc.state.relaySlots.map((s) => s.id).toList(),
        isNot(contains('slot-9')),
      );
      expect(repo.getDetailCalls, detailCalls, reason: 'tanpa GET ulang');
      expect(bloc.state.error, isNull);

      await bloc.close();
    });

    test(
      'take relay sukses porsi mendatang → masuk relaySlots, bukan mySlots',
      () async {
        final future = DateTime.now().add(const Duration(days: 2));
        final repo = FakeKhatamGroupRepository()
          ..takeSlotResult = sampleSlot(id: 'slot-9', date: future);
        final bloc = buildBloc(repo);

        bloc.add(const LoadGroupDetail());
        await _settle();

        bloc.add(const TakeRelaySlotEvent('slot-9'));
        await _settle();

        expect(
          bloc.state.relaySlots.map((s) => s.id).toList(),
          contains('slot-9'),
          reason: 'porsi mendatang tinggal di potongan relaySlots',
        );
        expect(bloc.state.mySlots, isEmpty);

        await bloc.close();
      },
    );

    test(
      'take relay RELAY_SLOT_ALREADY_TAKEN → reload + pesan, bukan error',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..takeSlotError = const ServerException(
            message: 'Porsi sudah diambil.',
            code: 'RELAY_SLOT_ALREADY_TAKEN',
            statusCode: 409,
          );
        final bloc = buildBloc(repo);

        bloc.add(const LoadGroupDetail());
        await expectLater(bloc.stream, emitsThrough(isA<GroupDetailState>()));

        bloc.add(const TakeRelaySlotEvent('slot-1'));

        await expectLater(
          bloc.stream,
          emitsThrough(
            isA<GroupDetailState>()
                .having(
                  (s) => s.message,
                  'pesan',
                  KhatamGroupMessage.slotTaken,
                )
                .having((s) => s.error, 'tanpa error', isNull),
          ),
        );

        await bloc.close();
      },
    );

    test('take relay gagal lain → error dengan kode', () async {
      final repo = FakeKhatamGroupRepository()
        ..takeSlotError = const ServerException(
          message: 'Bukan anggota grup.',
          code: 'GROUP_NOT_MEMBER',
          statusCode: 403,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await expectLater(bloc.stream, emitsThrough(isA<GroupDetailState>()));

      bloc.add(const TakeRelaySlotEvent('slot-1'));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.errorCode,
            'kode error',
            'GROUP_NOT_MEMBER',
          ),
        ),
      );

      await bloc.close();
    });

    test('rename → group ter-update', () async {
      final repo = FakeKhatamGroupRepository();
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await expectLater(bloc.stream, emitsThrough(isA<GroupDetailState>()));

      bloc.add(const RenameGroup('Khatam Baru'));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.group?.name,
            'nama baru',
            'Khatam Baru',
          ),
        ),
      );

      await bloc.close();
    });

    test('rename nama kosong → diabaikan (tak ada emit perubahan)', () async {
      final repo = FakeKhatamGroupRepository();
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await expectLater(bloc.stream, emitsThrough(isA<GroupDetailState>()));

      final before = bloc.state.group?.name;
      bloc.add(const RenameGroup('   '));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.group?.name, before);

      await bloc.close();
    });

    test('set consent sukses → visibilityOn sesuai', () async {
      final repo = FakeKhatamGroupRepository();
      final bloc = buildBloc(repo);

      bloc.add(const SetConsent(true));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.visibilityOn,
            'visibilityOn',
            true,
          ),
        ),
      );

      await bloc.close();
    });

    test('set consent gagal → sakelar kembali & error terisi', () async {
      final repo = _FailingConsentRepo();
      final bloc = buildBloc(repo);

      // Bawaan consent `true` (§3.20.0). Mematikannya lalu gagal → harus
      // kembali ke `true` (rollback dari perubahan nyata, bukan no-op).
      bloc.add(const SetConsent(false));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>()
              .having((s) => s.visibilityOn, 'kembali ke on', true)
              .having((s) => s.error, 'error', isNotNull),
        ),
      );

      await bloc.close();
    });

    test('delete → deleted true + pesan', () async {
      final repo = FakeKhatamGroupRepository();
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await expectLater(bloc.stream, emitsThrough(isA<GroupDetailState>()));

      bloc.add(const DeleteGroup());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>()
              .having((s) => s.deleted, 'deleted', true)
              .having((s) => s.message, 'pesan', KhatamGroupMessage.groupDeleted)
              .having((s) => s.error, 'tanpa error', isNull),
        ),
      );
      expect(repo.deleteGroupCalled, true);

      await bloc.close();
    });

    test('delete gagal → error, deleted false', () async {
      final repo = FakeKhatamGroupRepository()
        ..deleteGroupError = const ServerException(
          message: 'Hanya host yang dapat menghapus grup.',
          code: 'GROUP_HOST_ONLY',
          statusCode: 403,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await expectLater(bloc.stream, emitsThrough(isA<GroupDetailState>()));

      bloc.add(const DeleteGroup());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>()
              .having((s) => s.deleted, 'deleted', false)
              .having((s) => s.errorCode, 'kode error', 'GROUP_HOST_ONLY'),
        ),
      );

      await bloc.close();
    });

    test('load gagal → error + kode, grup tetap null', () async {
      final repo = FakeKhatamGroupRepository()
        ..getDetailError = const ServerException(
          message: 'Grup tidak ditemukan.',
          code: 'GROUP_NOT_FOUND',
          statusCode: 404,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.errorCode,
            'kode error',
            'GROUP_NOT_FOUND',
          ),
        ),
      );

      await bloc.close();
    });
  });

  group('GroupDetailBloc — giliran selesai dibaca (reaktif)', () {
    test(
      'sesi dibuat → kartu ditahan di readMySlots & dianggap selesai',
      () async {
        final slot = sampleSlot(id: 'mine-0');
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            mySlots: [slot],
            openRelayCount: 0,
          );
        final bloc = buildBloc(repo);
        bloc.add(const LoadGroupDetail());
        await _settle();

        await _emitSession(repo, slot.copyWith(status: RelayStatus.done));
        await _settle();

        final state = bloc.state;
        // Kartu lama diganti versi done di mySlots, dan ditahan di readMySlots.
        expect(state.myTurnDeckSlots.single.isDone, isTrue);
        expect(state.readMySlots.single.id, 'mine-0');
        expect(state.allMyTurnsRead, isTrue);
        // Ditandai baru selesai → deck menggesernya halus ke belakang.
        expect(state.justCompletedSlotId, 'mine-0');

        await bloc.close();
      },
    );

    test('sesi potongan (belum done) → tak ditandai justCompleted', () async {
      final slot = sampleSlot(id: 'mine-0');
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          mySlots: [slot],
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);
      bloc.add(const LoadGroupDetail());
      await _settle();

      // Menyimpan sesi baca sepotong: status tetap `taken`, bukan `done`.
      await _emitSession(repo, slot.copyWith(status: RelayStatus.taken));
      await _settle();

      final state = bloc.state;
      expect(state.justCompletedSlotId, isNull);
      expect(state.allMyTurnsRead, isFalse);

      await bloc.close();
    });

    test(
      'semua kartu done → allMyTurnsRead true, dek dianggap tuntas',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            // Server sudah mengeluarkan kartu done; ditahan lewat readMySlots.
            mySlots: const [],
            openRelayCount: 0,
          );
        final bloc = buildBloc(repo);
        bloc.add(const LoadGroupDetail());
        await _settle();

        await _emitSession(
          repo,
          sampleSlot(id: 'mine-0').copyWith(status: RelayStatus.done),
        );
        await _settle();

        expect(bloc.state.allMyTurnsRead, isTrue);

        await bloc.close();
      },
    );

    test('ada kartu missed → allMyTurnsRead tetap false', () async {
      final missedSlot = sampleSlot(id: 'mine-1')
          .copyWith(status: RelayStatus.missed);
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          mySlots: [missedSlot],
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);
      bloc.add(const LoadGroupDetail());
      await _settle();

      await _emitSession(
        repo,
        sampleSlot(id: 'mine-0').copyWith(status: RelayStatus.done),
      );
      await _settle();

      final state = bloc.state;
      expect(state.myTurnDeckSlots.length, 2);
      expect(state.allMyTurnsRead, isFalse);

      await bloc.close();
    });

    test(
      'refresh → kartu tahanan dibuang saat muncul lagi di mySlots',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            mySlots: const [],
            openRelayCount: 0,
          );
        final bloc = buildBloc(repo);
        bloc.add(const LoadGroupDetail());
        await _settle();

        await _emitSession(
          repo,
          sampleSlot(id: 'mine-0').copyWith(status: RelayStatus.done),
        );
        await _settle();
        expect(bloc.state.readMySlots.single.id, 'mine-0');

        // Server kembali mengirim slot itu di mySlots (mis. status bergeser) —
        // kartu tahanan tak boleh dobel.
        repo.detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          mySlots: [sampleSlot(id: 'mine-0')],
          openRelayCount: 0,
        );
        bloc.add(const LoadGroupDetail());
        await _settle();

        final state = bloc.state;
        expect(state.readMySlots, isEmpty);
        expect(state.myTurnDeckSlots.single.id, 'mine-0');
        expect(state.myTurnDeckSlots.single.isDone, isFalse);

        await bloc.close();
      },
    );

    test('sesi dibuat + payload memuat myProgressPercent → roster segar TANPA GET ulang', () async {
      final slot = sampleSlot(id: 'mine-0');
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          mySlots: [slot],
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);
      bloc.add(const LoadGroupDetail());
      await _settle();
      final detailCalls = repo.getDetailCalls;

      // Server (kontrak §3.20.20) mengirim progres pribadi pasca-catat:
      // 46 → 55. Klien cukup memakai angka itu, tanpa GET Detail tambahan.
      await _emitSession(
        repo,
        slot.copyWith(status: RelayStatus.done),
        myProgressPercent: 55,
      );
      await _settle();

      expect(
        bloc.state.members.single.progressPercent,
        55,
        reason: 'progres pribadi di roster langsung dari payload sesi',
      );
      expect(
        repo.getDetailCalls,
        detailCalls,
        reason: 'nol request tambahan saat payload membawa angkanya',
      );

      await bloc.close();
    });

    test('sesi dibuat tanpa myProgressPercent (null) → roster TIDAK diubah, tanpa GET', () async {
      final slot = sampleSlot(id: 'mine-0');
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          mySlots: [slot],
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);
      bloc.add(const LoadGroupDetail());
      await _settle();
      final detailCalls = repo.getDetailCalls;

      await _emitSession(repo, slot.copyWith(status: RelayStatus.done));
      await _settle();

      // Angka pribadi dibiarkan apa adanya (46 dari load pertama) — tanpa
      // refresh roster apa pun.
      expect(bloc.state.members.single.progressPercent, 46);
      expect(
        repo.getDetailCalls,
        detailCalls,
        reason: 'tanpa GET ulang: angka null tak memicu pengambilan roster',
      );

      await bloc.close();
    });

    test(
      'sesi dibuat dengan myProgressPercent 0 → roster TIDAK diubah, tanpa GET',
      () async {
        final slot = sampleSlot(id: 'mine-0');
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            mySlots: [slot],
            openRelayCount: 0,
          );
        final bloc = buildBloc(repo);
        bloc.add(const LoadGroupDetail());
        await _settle();
        final detailCalls = repo.getDetailCalls;

        await _emitSession(
          repo,
          slot.copyWith(status: RelayStatus.done),
          myProgressPercent: 0,
        );
        await _settle();

        expect(
          bloc.state.members.single.progressPercent,
          46,
          reason: '0 dianggap tak informatif → angka lama dibiarkan',
        );
        expect(repo.getDetailCalls, detailCalls, reason: 'tanpa GET ulang');

        await bloc.close();
      },
    );

    test(
      'sesi dibuat + myProgressPercent → dek "Giliranku" tetap utuh',
      () async {
        final slot = sampleSlot(id: 'mine-0');
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            mySlots: [slot],
            openRelayCount: 0,
          );
        final bloc = buildBloc(repo);
        bloc.add(const LoadGroupDetail());
        await _settle();

        await _emitSession(
          repo,
          slot.copyWith(status: RelayStatus.done),
          myProgressPercent: 55,
        );
        await _settle();

        final state = bloc.state;
        expect(state.readMySlots.single.id, 'mine-0');
        expect(state.myTurnDeckSlots.single.isDone, isTrue);
        expect(state.members.single.progressPercent, 55);

        await bloc.close();
      },
    );
  });

  group('GroupDetailBloc — paginasi bagian terbuka (§3.20.4)', () {
    test(
      'load Detail → langsung muat page 1 status=open dari §3.20.4',
      () async {
        final repo = FakeKhatamGroupRepository()
          // Cuplikan §3.20.3 (teaser) — TIDAK dipakai bilah berpaginasi.
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            openRelayCount: 12,
          )
          // Sumber tunggal bilah: halaman 1 §3.20.4.
          ..relaySlotPages = {
            1: RelaySlotPage(
              slots: [
                sampleSlot(id: 'open-1', open: true),
                sampleSlot(id: 'open-2', open: true),
              ],
              page: 1,
              limit: 5,
              totalItems: 12,
              totalPages: 3,
              hasNextPage: true,
            ),
          };
        final bloc = buildBloc(repo);

        bloc.add(const LoadGroupDetail());
        await _settle();

        expect(bloc.state.openRelaySlots.map((e) => e.id).toList(), [
          'open-1',
          'open-2',
        ], reason: 'bilah dari §3.20.4 page 1, bukan teaser §3.20.3');
        expect(bloc.state.openRelayPage, 1);
        expect(bloc.state.openRelayHasNextPage, isTrue);
        expect(bloc.state.openRelayCount, 12, reason: 'badge total §3.20.3');
        expect(bloc.state.isLoadingOpenSlots, isFalse);

        expect(repo.lastRelaySlotsStatus, 'open');
        expect(repo.lastRelaySlotsPage, 1);

        await bloc.close();
      },
    );

    test(
      'LoadMoreOpenRelaySlots → minta page 2, tambah tanpa duplikat',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            openRelayCount: 12,
          )
          ..relaySlotPages = {
            1: RelaySlotPage(
              slots: [
                sampleSlot(id: 'open-1', open: true),
                sampleSlot(id: 'open-2', open: true),
              ],
              page: 1,
              limit: 5,
              totalItems: 12,
              totalPages: 3,
              hasNextPage: true,
            ),
            2: RelaySlotPage(
              slots: [
                sampleSlot(id: 'open-2', open: true), // sengaja dobel
                sampleSlot(id: 'open-3', open: true),
              ],
              page: 2,
              limit: 5,
              totalItems: 12,
              totalPages: 3,
              hasNextPage: true,
            ),
          };
        final bloc = buildBloc(repo);

        bloc.add(const LoadGroupDetail());
        // Tunggu page 1 beres (muat detail + page 1 §3.20.4).
        await _settle();
        expect(bloc.state.openRelayPage, 1);
        expect(bloc.state.openRelaySlots.map((e) => e.id).toList(), [
          'open-1',
          'open-2',
        ]);

        bloc.add(const LoadMoreOpenRelaySlots());
        await _settle();

        expect(bloc.state.openRelaySlots.map((e) => e.id).toList(), [
          'open-1',
          'open-2',
          'open-3',
        ], reason: 'halaman 2 ditambahkan tanpa duplikat');
        expect(bloc.state.openRelayPage, 2);
        expect(bloc.state.openRelayHasNextPage, isTrue);
        expect(bloc.state.isLoadingMoreOpenSlots, isFalse);
        expect(repo.lastRelaySlotsPage, 2);

        await bloc.close();
      },
    );

    test('halaman terakhir → hasNextPage false, LoadMore diabaikan', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          openRelayCount: 1,
        )
        ..relaySlotPages = {
          1: RelaySlotPage(
            slots: [sampleSlot(id: 'open-1', open: true)],
            page: 1,
            limit: 5,
            totalItems: 1,
            totalPages: 1,
            hasNextPage: false,
          ),
        };
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();
      expect(bloc.state.openRelayHasNextPage, isFalse);
      final callsAfterLoad = repo.getRelaySlotsCalls;

      bloc.add(const LoadMoreOpenRelaySlots());
      await _settle();

      expect(repo.getRelaySlotsCalls, callsAfterLoad);

      await bloc.close();
    });

    test('halaman pertama gagal → bilah kosong, paginasi dihentikan', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          openRelayCount: 9,
        )
        ..relaySlotsError = const ServerException(
          message: 'Gagal memuat.',
          code: 'INTERNAL',
          statusCode: 500,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();

      expect(bloc.state.openRelaySlots, isEmpty);
      expect(bloc.state.isLoadingOpenSlots, isFalse);
      expect(bloc.state.openRelayHasNextPage, isFalse);

      await bloc.close();
    });
  });

  group('GroupDetailBloc — sinkron porsi diambil di layar lain', () {
    test(
      'kabar take dari grup ini → porsi dibuang lokal tanpa hit API',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            openRelayCount: 2,
          )
          // Bilah berpaginasi bersumber §3.20.4.
          ..relaySlotPages = {
            1: RelaySlotPage(
              slots: [
                sampleSlot(id: 'open-1', open: true),
                sampleSlot(id: 'open-2', open: true),
              ],
              page: 1,
              limit: 5,
              totalItems: 2,
              totalPages: 1,
              hasNextPage: false,
            ),
          };
        final notifier = RelaySlotTakeNotifier();
        final bloc = buildBloc(repo, notifier: notifier);

        bloc.add(const LoadGroupDetail());
        await _settle();
        final detailCalls = repo.getDetailCalls;

        // Layar lain (mis. Papan giliran) mengabarkan porsi diambil.
        notifier.announceTaken(groupId: 'grp-1', slotId: 'open-1');

        await expectLater(
          bloc.stream,
          emitsThrough(
            isA<GroupDetailState>()
                .having(
                  (s) => s.openRelaySlots.map((e) => e.id).toList(),
                  'porsi terbuang',
                  ['open-2'],
                )
                .having((s) => s.openRelayCount, 'total turun', 1),
          ),
        );
        // Tak ada panggilan detail baru — sinkron murni dari state lokal.
        expect(repo.getDetailCalls, detailCalls);

        await bloc.close();
      },
    );

    test('kabar take grup LAIN → diabaikan', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: const [],
          openRelayCount: 1,
        )
        ..relaySlotPages = {
          1: RelaySlotPage(
            slots: [sampleSlot(id: 'open-1', open: true)],
            page: 1,
            limit: 5,
            totalItems: 1,
            totalPages: 1,
            hasNextPage: false,
          ),
        };
      final notifier = RelaySlotTakeNotifier();
      final bloc = buildBloc(repo, notifier: notifier);

      bloc.add(const LoadGroupDetail());
      await _settle();
      final before = bloc.state.openRelaySlots.length;

      notifier.announceTaken(groupId: 'grp-lain', slotId: 'open-1');
      await _settle();

      expect(bloc.state.openRelaySlots.length, before);

      await bloc.close();
    });

    test(
      'kabar take porsi yang tidak ada di daftar → state tak berubah',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..detail = GroupDetail(
            group: sampleGroup(),
            members: const [sampleMember],
            relaySlots: const [],
            openRelayCount: 1,
          )
          ..relaySlotPages = {
            1: RelaySlotPage(
              slots: [sampleSlot(id: 'open-1', open: true)],
              page: 1,
              limit: 5,
              totalItems: 1,
              totalPages: 1,
              hasNextPage: false,
            ),
          };
        final notifier = RelaySlotTakeNotifier();
        final bloc = buildBloc(repo, notifier: notifier);

        bloc.add(const LoadGroupDetail());
        await _settle();
        final before = bloc.state.openRelaySlots.length;

        notifier.announceTaken(groupId: 'grp-1', slotId: 'tak-ada');
        await _settle();

        expect(bloc.state.openRelaySlots.length, before);

        await bloc.close();
      },
    );

    test('start ditolak 409 pending → roster dirapikan dari pendingMembers '
        '(tanpa GET ulang)', () async {
      // Layar menampilkan 4 anggota seolah masih pending (data basi).
      final repo = _PendingStartRepo(const [
        {'userId': 'm-2', 'name': 'Budi'},
        {'userId': 'm-4', 'name': 'Sari'},
      ]);
      repo.detail = GroupDetail(
        group: sampleGroup(),
        members: [
          _member('m-host', GroupMemberStatus.active),
          _member('m-1', GroupMemberStatus.pending),
          _member('m-2', GroupMemberStatus.pending),
          _member('m-3', GroupMemberStatus.pending),
          _member('m-4', GroupMemberStatus.pending),
        ],
        relaySlots: const [],
        openRelayCount: 0,
      );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();

      bloc.add(const StartGroup());
      await _settle();

      // Hanya m-2 & m-4 yang benar-benar pending; sisanya jadi aktif.
      final byId = {for (final m in bloc.state.members) m.id: m};
      expect(byId['m-1']!.membershipStatus, GroupMemberStatus.active);
      expect(byId['m-2']!.membershipStatus, GroupMemberStatus.pending);
      expect(byId['m-3']!.membershipStatus, GroupMemberStatus.active);
      expect(byId['m-4']!.membershipStatus, GroupMemberStatus.pending);
      expect(bloc.state.errorCode, 'GROUP_MEMBERS_PENDING');
      expect(bloc.state.isActionInProgress, isFalse);
      // Tanpa force — belum start paksa.
      expect(repo.lastStartForce, isFalse);

      await bloc.close();
    });

    test(
      'start ditolak 409 pending → image dari payload ikut disalin',
      () async {
        // Server adalah sumber terbaru: ia membawa foto untuk anggota pending.
        final repo = _PendingStartRepo(const [
          {
            'userId': 'm-2',
            'name': 'Budi',
            'image': 'https://lh3.googleusercontent.com/a/budi',
          },
          // Sari sudah mencabut fotonya → server kirim null.
          {'userId': 'm-4', 'name': 'Sari', 'image': null},
        ]);
        repo.detail = GroupDetail(
          group: sampleGroup(),
          members: [
            _member('m-host', GroupMemberStatus.active),
            // Roster lokal masih memegang foto lama untuk Sari.
            _member(
              'm-2',
              GroupMemberStatus.pending,
            ).copyWith(image: () => 'https://lh3.googleusercontent.com/a/lama'),
            _member('m-4', GroupMemberStatus.pending).copyWith(
              image: () => 'https://lh3.googleusercontent.com/a/lama-sari',
            ),
          ],
          relaySlots: const [],
          openRelayCount: 0,
        );
        final bloc = buildBloc(repo);

        bloc.add(const LoadGroupDetail());
        await _settle();

        bloc.add(const StartGroup());
        await _settle();

        final byId = {for (final m in bloc.state.members) m.id: m};
        // Foto terbaru dari server menang atas roster lokal yang basi.
        expect(byId['m-2']!.image, 'https://lh3.googleusercontent.com/a/budi');
        // Server bilang null → foto lama dibuang, bukan dipertahankan.
        expect(byId['m-4']!.image, isNull);
        // Anggota yang tak ada di payload tak kehilangan fotonya.
        expect(byId['m-host']!.image, isNull);

        await bloc.close();
      },
    );

    test('start gagal (bukan pending) → roster tak disentuh', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: [
            _member('m-host', GroupMemberStatus.active),
            _member('m-1', GroupMemberStatus.pending),
          ],
          relaySlots: const [],
          openRelayCount: 0,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();

      repo.startError = const ServerException(
        message: 'boom',
        code: 'GROUP_ALREADY_STARTED',
        statusCode: 409,
      );
      bloc.add(const StartGroup());
      await _settle();

      // Roster tetap seperti semula — tak ada rekonsiliasi untuk galat lain.
      final byId = {for (final m in bloc.state.members) m.id: m};
      expect(byId['m-1']!.membershipStatus, GroupMemberStatus.pending);
      expect(bloc.state.errorCode, 'GROUP_ALREADY_STARTED');
      expect(bloc.state.isActionInProgress, isFalse);

      await bloc.close();
    });
  });

  group('GroupDetailBloc — grup diperbarui di layar lain (reaktif)', () {
    test('kabar updated dari grup ini → group di state ikut mutakhir, tanpa hit API', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(name: 'Khatam Lama'),
          members: const [sampleMember],
          relaySlots: const [],
          openRelayCount: 0,
        )
        // Bentuk grup terbaru yang dikembalikan server saat `PATCH`.
        ..updatedGroup = sampleGroup(name: 'Khatam Baru');
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();
      expect(bloc.state.group?.name, 'Khatam Lama');
      final detailCalls = repo.getDetailCalls;

      // Layar lain (mis. Kelola grup) menyimpan nama baru. Repo palsu
      // memancarkan `GroupChangeKind.updated` di dalam `updateGroup`, sama
      // seperti repository sungguhan.
      await repo.updateGroup(
        const UpdateGroupParams(groupId: 'grp-1', name: 'Khatam Baru'),
      );

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.group?.name,
            'nama grup terbaru',
            'Khatam Baru',
          ),
        ),
      );
      // Tanpa `GET /groups/{id}` ulang — sinkron murni dari kabar stream.
      expect(repo.getDetailCalls, detailCalls);

      await bloc.close();
    });

    test('kabar updated grup LAIN → diabaikan', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(name: 'Khatam Lama'),
          members: const [sampleMember],
          relaySlots: const [],
          openRelayCount: 0,
        )
        ..updatedGroup = sampleGroup(id: 'grp-lain', name: 'Grup Lain');
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await _settle();

      await repo.updateGroup(
        const UpdateGroupParams(groupId: 'grp-lain', name: 'Grup Lain'),
      );
      await _settle();

      expect(bloc.state.group?.name, 'Khatam Lama');

      await bloc.close();
    });

    test(
      'updated saat Detail belum termuat → tak menghidupkan grup dari nol',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..updatedGroup = sampleGroup(name: 'Khatam Baru');
        final bloc = buildBloc(repo);

        // Belum ada `LoadGroupDetail` — state masih kosong.
        await repo.updateGroup(
          const UpdateGroupParams(groupId: 'grp-1', name: 'Khatam Baru'),
        );
        await _settle();

        expect(bloc.state.group, isNull);

        await bloc.close();
      },
    );
    test('seed grup lobby → state terisi tanpa GET detail', () async {
      final repo = FakeKhatamGroupRepository();
      final bloc = buildBloc(repo);
      final seeded = sampleGroup(isStarted: false);

      bloc.add(SeedGroupDetail(seeded));

      await expectLater(
        bloc.stream,
        emits(
          isA<GroupDetailState>()
              .having((s) => s.isLoading, 'loading', false)
              .having((s) => s.group?.id, 'grup', 'grp-1')
              .having((s) => s.group?.isStarted, 'isStarted', false),
        ),
      );
      expect(repo.getDetailCalls, 0);

      await bloc.close();
    });
  });
}

/// Repo yang menolak set consent untuk menguji rollback sakelar.
class _FailingConsentRepo extends FakeKhatamGroupRepository {
  @override
  Future<bool> setGroupConsent(String groupId, bool visibilityOn) async {
    throw const ServerException(
      message: 'Gagal menyimpan preferensi.',
      code: 'PRIVACY_UPDATE_FAILED',
      statusCode: 500,
    );
  }
}

/// Repo yang menolak start dengan `409 GROUP_MEMBERS_PENDING`, membawa daftar
/// pending otoritatif di `data.pendingMembers` (§3.20.5).
class _PendingStartRepo extends FakeKhatamGroupRepository {
  _PendingStartRepo(this.pendingPayload);

  final List<Map<String, dynamic>> pendingPayload;

  @override
  Future<KhatamGroup> startGroup(
    String groupId, {
    bool force = false,
    bool startNow = false,
  }) async {
    lastStartForce = force;
    lastStartNow = startNow;
    throw ServerException(
      message: 'some invited members have not accepted yet',
      code: 'GROUP_MEMBERS_PENDING',
      statusCode: 409,
      data: {'pendingMembers': pendingPayload},
    );
  }
}

/// Anggota roster dengan status awal [status].
KhatamGroupMember _member(String id, GroupMemberStatus status) =>
    KhatamGroupMember(
      id: id,
      name: id,
      isHost: id == 'm-host',
      hasConsent: true,
      membershipStatus: status,
    );

/// Beri kesempatan seluruh microtask handler BLoC selesai (muat detail →
/// page 1 → page berikutnya) sebelum memeriksa `bloc.state`.
Future<void> _settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Pancarkan kabar "sesi baca giliran dibuat" dari repo palsu, seolah server
/// mengabarkan [slot] (biasanya versi `done`) lewat `onGroupSessionCreated`.
///
/// [myProgressPercent] disertakan bila server (kontrak baru §3.20.20) ikut
/// mengirim progres pribadi pemanggil di payload sesi.
Future<void> _emitSession(
  FakeKhatamGroupRepository repo,
  KhatamRelaySlot slot, {
  int? myProgressPercent,
}) async {
  const pos = Position(
    page: 3,
    surah: 2,
    verse: 1,
    juz: 1,
    surahNameId: 'Al-Baqarah',
    surahNameArabic: 'البقرة',
  );
  final startedAt = DateTime(2026, 9, 13, 5);
  final endedAt = DateTime(2026, 9, 13, 6);
  const durationSeconds = 3600;

  repo.createSessionResult = GroupSessionCreatedResult(
    session: KhatamGroupReadingSession(
      id: 'sess-${slot.id}',
      groupId: 'grp-1',
      slotId: slot.id,
      start: pos,
      startedAt: startedAt,
      endedAt: endedAt,
      duration: ReadingDuration(seconds: 3600, minutes: 60, hours: 1.0),
    ),
    slot: slot,
    collectiveProgressPercent: 50,
    myProgressPercent: myProgressPercent,
  );
  await repo.createGroupReadingSession(
    CreateGroupReadingSessionParams(
      groupId: 'grp-1',
      slotId: slot.id,
      start: pos,
      startedAt: startedAt,
      endedAt: endedAt,
      durationSeconds: durationSeconds,
    ),
  );
}

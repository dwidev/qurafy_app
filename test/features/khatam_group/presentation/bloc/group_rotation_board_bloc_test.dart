import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/services/relay_slot_take_notifier.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/regenerate_group_relay_slots_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/take_relay_slot_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/rotation_board/group_rotation_board_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/l10n/khatam_group_labels.dart';

import 'fakes/fake_khatam_group_repository.dart';

GroupRotationBoardBloc buildBloc(
  FakeKhatamGroupRepository repo, {
  String groupId = 'grp-1',
  RelaySlotTakeNotifier? notifier,
}) => GroupRotationBoardBloc(
  groupId,
  GetGroupRelaySlotsUseCase(repo),
  TakeRelaySlotUseCase(repo),
  RegenerateGroupRelaySlotsUseCase(repo),
  notifier ?? RelaySlotTakeNotifier(),
);

void main() {
  group('GroupRotationBoardBloc', () {
    test(
      'load halaman pertama → slots terisi, hasNextPage dari paginasi',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..relaySlotPage = RelaySlotPage(
            slots: [sampleSlot(id: 'slot-1')],
            page: 1,
            limit: 20,
            totalItems: 63,
            totalPages: 4,
            hasNextPage: true,
          );
        final bloc = buildBloc(repo);

        bloc.add(const LoadRelaySlots());

        await expectLater(
          bloc.stream,
          emitsThrough(
            isA<GroupRotationBoardState>()
                .having((s) => s.isLoading, 'loading', false)
                .having((s) => s.slots.length, 'jumlah slot', 1)
                .having((s) => s.hasNextPage, 'hasNextPage', true),
          ),
        );

        await bloc.close();
      },
    );

    test(
      'LoadMore menambahkan slot halaman berikutnya, bukan menimpa',
      () async {
        final repo = _PagingRepo();
        final bloc = buildBloc(repo);

        bloc.add(const LoadRelaySlots());
        await expectLater(
          bloc.stream,
          emitsThrough(isA<GroupRotationBoardState>()),
        );

        bloc.add(const LoadMoreRelaySlots());

        await expectLater(
          bloc.stream,
          emitsThrough(
            isA<GroupRotationBoardState>()
                .having((s) => s.slots.length, 'total slot', 2)
                .having((s) => s.slots.last.id, 'slot terakhir', 'slot-p2'),
          ),
        );
        expect(repo.getRelaySlotsCalls, 2);

        await bloc.close();
      },
    );

    test('LoadMore diabaikan saat tidak ada halaman berikutnya', () async {
      final repo = FakeKhatamGroupRepository()
        ..relaySlotPage = RelaySlotPage(
          slots: [sampleSlot()],
          page: 1,
          limit: 20,
          totalItems: 1,
          totalPages: 1,
          hasNextPage: false,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadRelaySlots());
      await expectLater(
        bloc.stream,
        emitsThrough(isA<GroupRotationBoardState>()),
      );

      final callsBefore = repo.getRelaySlotsCalls;
      bloc.add(const LoadMoreRelaySlots());
      await Future<void>.delayed(Duration.zero);

      expect(repo.getRelaySlotsCalls, callsBefore);

      await bloc.close();
    });

    test(
      'take slot sukses → papan diperbarui dari respons take, tanpa GET ulang',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..relaySlotPage = RelaySlotPage(
            slots: [sampleSlot(id: 'slot-1', open: true)],
            page: 1,
            limit: 20,
            totalItems: 1,
            totalPages: 1,
            hasNextPage: false,
          );
        final bloc = buildBloc(repo);

        bloc.add(const LoadRelaySlots());
        await expectLater(
          bloc.stream,
          emitsThrough(isA<GroupRotationBoardState>()),
        );
        final callsAfterLoad = repo.getRelaySlotsCalls;

        bloc.add(const TakeRelaySlotFromBoard('slot-1'));

        await expectLater(
          bloc.stream,
          emitsThrough(
            isA<GroupRotationBoardState>()
                .having(
                  (s) => s.message,
                  'pesan',
                  KhatamGroupMessage.slotTaken,
                )
                // Respons `take` (§3.20.6) menggantikan baris lama di tempat:
                // porsi tak lagi terbuka, status jadi `taken`.
                .having(
                  (s) => s.slots.single.isOpenForRelay,
                  'tak lagi terbuka',
                  false,
                )
                .having((s) => s.slots.single.isTaken, 'jadi diambil', true),
          ),
        );
        expect(
          repo.getRelaySlotsCalls,
          callsAfterLoad,
          reason: 'tanpa GET ulang',
        );

        await bloc.close();
      },
    );

    test('take pada filter open → baris dibuang, tanpa GET ulang', () async {
      final repo = FakeKhatamGroupRepository()
        ..relaySlotPage = RelaySlotPage(
          slots: [sampleSlot(id: 'slot-1', open: true)],
          page: 1,
          limit: 20,
          totalItems: 1,
          totalPages: 1,
          hasNextPage: false,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadRelaySlots(status: 'open'));
      await expectLater(
        bloc.stream,
        emitsThrough(isA<GroupRotationBoardState>()),
      );
      final callsAfterLoad = repo.getRelaySlotsCalls;

      bloc.add(const TakeRelaySlotFromBoard('slot-1'));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupRotationBoardState>().having(
            (s) => s.slots,
            'porsi yang tak lagi terbuka dibuang',
            isEmpty,
          ),
        ),
      );
      expect(
        repo.getRelaySlotsCalls,
        callsAfterLoad,
        reason: 'tanpa GET ulang',
      );

      await bloc.close();
    });

    test('take slot sukses → mengabarkan porsi diambil ke notifier', () async {
      final repo = FakeKhatamGroupRepository();
      final notifier = RelaySlotTakeNotifier();
      final bloc = buildBloc(repo, notifier: notifier);

      final announced = <RelaySlotTakenEvent>[];
      final sub = notifier.stream.listen(announced.add);

      bloc.add(const LoadRelaySlots());
      await expectLater(
        bloc.stream,
        emitsThrough(isA<GroupRotationBoardState>()),
      );

      bloc.add(const TakeRelaySlotFromBoard('slot-9'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupRotationBoardState>().having(
            (s) => s.message,
            'pesan',
            KhatamGroupMessage.slotTaken,
          ),
        ),
      );
      // Beri kesempatan siaran sampai ke pendengar.
      await Future<void>.delayed(Duration.zero);

      expect(announced, hasLength(1));
      expect(announced.single.groupId, 'grp-1');
      expect(announced.single.slotId, 'slot-9');
      // Kabar membawa porsi hasil take agar Detail bisa menaruhnya di
      // "Giliranku" tanpa `GET` ulang.
      expect(announced.single.slot?.id, 'slot-9');
      expect(announced.single.slot?.isOpenForRelay, isFalse);

      await sub.cancel();
      await bloc.close();
    });

    test(
      'take ALREADY_TAKEN → tetap mengabarkan porsi tidak lagi terbuka',
      () async {
        final repo = FakeKhatamGroupRepository()
          ..takeSlotError = const ServerException(
            message: 'Sudah diambil.',
            code: 'RELAY_SLOT_ALREADY_TAKEN',
            statusCode: 409,
          );
        final notifier = RelaySlotTakeNotifier();
        final bloc = buildBloc(repo, notifier: notifier);

        final announced = <RelaySlotTakenEvent>[];
        final sub = notifier.stream.listen(announced.add);

        bloc.add(const LoadRelaySlots());
        await expectLater(
          bloc.stream,
          emitsThrough(isA<GroupRotationBoardState>()),
        );

        bloc.add(const TakeRelaySlotFromBoard('slot-9'));
        await expectLater(
          bloc.stream,
          emitsThrough(
            isA<GroupRotationBoardState>().having(
              (s) => s.message,
              'pesan',
              KhatamGroupMessage.slotTaken,
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(announced, hasLength(1));
        expect(announced.single.slotId, 'slot-9');

        await sub.cancel();
        await bloc.close();
      },
    );

    test('take slot ALREADY_TAKEN → reload + pesan, tanpa error', () async {
      final repo = FakeKhatamGroupRepository()
        ..takeSlotError = const ServerException(
          message: 'Sudah diambil.',
          code: 'RELAY_SLOT_ALREADY_TAKEN',
          statusCode: 409,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadRelaySlots());
      await expectLater(
        bloc.stream,
        emitsThrough(isA<GroupRotationBoardState>()),
      );

      bloc.add(const TakeRelaySlotFromBoard('slot-1'));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupRotationBoardState>()
              .having(
                (s) => s.message,
                'pesan',
                KhatamGroupMessage.slotTaken,
              )
              .having((s) => s.error, 'tanpa error', isNull),
        ),
      );

      await bloc.close();
    });

    test('load gagal → error dengan kode', () async {
      final repo = FakeKhatamGroupRepository()
        ..relaySlotsError = const ServerException(
          message: 'Bukan anggota.',
          code: 'GROUP_NOT_MEMBER',
          statusCode: 403,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadRelaySlots());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupRotationBoardState>().having(
            (s) => s.errorCode,
            'kode error',
            'GROUP_NOT_MEMBER',
          ),
        ),
      );

      await bloc.close();
    });
  });
}

/// Repo berpaginasi dua halaman untuk menguji `LoadMore`.
class _PagingRepo extends FakeKhatamGroupRepository {
  @override
  Future<RelaySlotPage> getGroupRelaySlots(
    String groupId, {
    int page = 1,
    int limit = 20,
    String status = 'all',
    String? date,
    bool mine = false,
    String sort = 'oldest',
  }) async {
    getRelaySlotsCalls++;
    lastRelaySlotsPage = page;
    if (page == 1) {
      return RelaySlotPage(
        slots: [sampleSlot(id: 'slot-p1')],
        page: 1,
        limit: limit,
        totalItems: 2,
        totalPages: 2,
        hasNextPage: true,
      );
    }
    return RelaySlotPage(
      slots: [sampleSlot(id: 'slot-p2')],
      page: 2,
      limit: limit,
      totalItems: 2,
      totalPages: 2,
      hasNextPage: false,
    );
  }
}

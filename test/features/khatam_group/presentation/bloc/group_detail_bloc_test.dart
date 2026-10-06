import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/delete_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_detail_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/restore_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/set_group_consent_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/start_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/take_relay_slot_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/update_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/group_detail/group_detail_bloc.dart';

import 'fakes/fake_khatam_group_repository.dart';

GroupDetailBloc buildBloc(
  FakeKhatamGroupRepository repo, {
  String groupId = 'grp-1',
}) => GroupDetailBloc(
  groupId,
  GetGroupDetailUseCase(repo),
  StartGroupUseCase(repo),
  TakeRelaySlotUseCase(repo),
  UpdateGroupUseCase(repo),
  SetGroupConsentUseCase(repo),
  RestoreGroupUseCase(repo),
  DeleteGroupUseCase(repo),
);

void main() {
  group('GroupDetailBloc', () {
    test('load → memuat group, members, relaySlots, openRelaySlots', () async {
      final repo = FakeKhatamGroupRepository()
        ..detail = GroupDetail(
          group: sampleGroup(),
          members: const [sampleMember],
          relaySlots: [sampleSlot()],
          openRelaySlots: [sampleSlot(id: 'open-1', open: true)],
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

    test('take relay sukses → reload + pesan netral', () async {
      final repo = FakeKhatamGroupRepository();
      final bloc = buildBloc(repo);

      bloc.add(const LoadGroupDetail());
      await expectLater(bloc.stream, emitsThrough(isA<GroupDetailState>()));

      bloc.add(const TakeRelaySlotEvent('slot-1'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>().having(
            (s) => s.message,
            'pesan',
            'Giliran diambil. Sekarang milikmu.',
          ),
        ),
      );
      expect(repo.takeSlotCalls, 1);

      await bloc.close();
    });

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
                  'Giliran diambil. Sekarang milikmu.',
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

      bloc.add(const SetConsent(true));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupDetailState>()
              .having((s) => s.visibilityOn, 'kembali ke off', false)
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
              .having((s) => s.message, 'pesan', 'Grup dihapus permanen.')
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

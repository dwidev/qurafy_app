import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/create_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_my_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/join_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/leave_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/my_group/my_group_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/l10n/khatam_group_labels.dart';

import 'fakes/fake_khatam_group_repository.dart';

MyGroupBloc buildBloc(FakeKhatamGroupRepository repo) => MyGroupBloc(
  GetMyGroupUseCase(repo),
  CreateGroupUseCase(repo),
  JoinGroupUseCase(repo),
  LeaveGroupUseCase(repo),
);

void main() {
  group('MyGroupBloc', () {
    test('empty → MyGroupEmpty saat tidak ada grup', () async {
      final bloc = buildBloc(FakeKhatamGroupRepository());

      bloc.add(const LoadMyGroup());
      await expectLater(bloc.stream, emitsThrough(isA<MyGroupEmpty>()));

      await bloc.close();
    });

    test('empty → loaded saat ada grup', () async {
      final repo = FakeKhatamGroupRepository()..myGroup = sampleGroup();
      final bloc = buildBloc(repo);

      bloc.add(const LoadMyGroup());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupLoaded>().having(
            (s) => s.group.name,
            'nama grup',
            'Khatam Keluarga',
          ),
        ),
      );

      await bloc.close();
    });

    test('create → MyGroupLoaded dengan grup baru', () async {
      final repo = FakeKhatamGroupRepository();
      final bloc = buildBloc(repo);

      bloc.add(
        const CreateGroupEvent(
          name: 'Khatam Baru',
          targetDate: '2026-12-01',
          timezone: 'Asia/Jakarta',
        ),
      );

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupLoaded>().having(
            (s) => s.group.name,
            'nama',
            'Khatam Baru',
          ),
        ),
      );

      await bloc.close();
    });

    test('join → MyGroupLoaded + pesan bila porsi dihitung ulang', () async {
      final repo = FakeKhatamGroupRepository()
        ..joinResult = JoinGroupResult(
          group: sampleGroup(name: 'Khatam Grup'),
          portionsRecalculated: true,
        );
      final bloc = buildBloc(repo);

      bloc.add(const JoinGroupEvent(code: 'QRF-8K2M'));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupLoaded>().having(
            (s) => s.message,
            'pesan',
            KhatamGroupMessage.portionsRecalculated,
          ),
        ),
      );

      await bloc.close();
    });

    test('join tanpa hitung ulang → tanpa pesan', () async {
      final repo = FakeKhatamGroupRepository()
        ..joinResult = JoinGroupResult(
          group: sampleGroup(name: 'Khatam Grup'),
          portionsRecalculated: false,
        );
      final bloc = buildBloc(repo);

      bloc.add(const JoinGroupEvent(code: 'QRF-8K2M'));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupLoaded>().having((s) => s.message, 'pesan', isNull),
        ),
      );

      await bloc.close();
    });

    test('ClearMyGroupMessage menghapus pesan', () async {
      final repo = FakeKhatamGroupRepository()
        ..joinResult = JoinGroupResult(
          group: sampleGroup(name: 'Khatam Grup'),
          portionsRecalculated: true,
        );
      final bloc = buildBloc(repo);

      bloc.add(const JoinGroupEvent(code: 'QRF-8K2M'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupLoaded>().having(
            (s) => s.message,
            'pesan',
            KhatamGroupMessage.portionsRecalculated,
          ),
        ),
      );

      bloc.add(const ClearMyGroupMessage());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupLoaded>().having((s) => s.message, 'pesan', isNull),
        ),
      );

      await bloc.close();
    });

    test('join kode kosong → MyGroupFailure INVITE_CODE_NOT_FOUND', () async {
      final bloc = buildBloc(FakeKhatamGroupRepository());

      bloc.add(const JoinGroupEvent(code: '   '));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupFailure>().having(
            (s) => s.code,
            'kode error',
            'INVITE_CODE_NOT_FOUND',
          ),
        ),
      );

      await bloc.close();
    });

    test('leave → MyGroupEmpty setelah keluar', () async {
      final repo = FakeKhatamGroupRepository()..myGroup = sampleGroup();
      final bloc = buildBloc(repo);

      bloc.add(const LoadMyGroup());
      await expectLater(bloc.stream, emitsThrough(isA<MyGroupLoaded>()));

      // Setelah loaded, keluar grup.
      bloc.add(const LeaveGroupEvent());
      await expectLater(bloc.stream, emitsThrough(isA<MyGroupEmpty>()));

      await bloc.close();
    });

    test('load gagal → MyGroupFailure dengan kode', () async {
      final repo = _FailingGetMyGroupRepo();
      final bloc = buildBloc(repo);

      bloc.add(const LoadMyGroup());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupFailure>().having(
            (s) => s.code,
            'kode error',
            'NETWORK_ERROR',
          ),
        ),
      );

      await bloc.close();
    });

    test('refresh: grup hilang (GROUP_NOT_FOUND) → MyGroupEmpty', () async {
      final repo = _SwitchableGetMyGroupRepo()..myGroup = sampleGroup();
      final bloc = buildBloc(repo);

      // Mula-mula grup termuat.
      bloc.add(const LoadMyGroup());
      await expectLater(bloc.stream, emitsThrough(isA<MyGroupLoaded>()));

      // Host menghapus grup → refresh membalas 404.
      repo.error = const ServerException(
        message: 'Grup tidak ditemukan.',
        code: 'GROUP_NOT_FOUND',
        statusCode: 404,
      );
      bloc.add(const RefreshMyGroup());

      // Grup lama TIDAK dipertahankan — kembali ke keadaan kosong.
      await expectLater(bloc.stream, emitsThrough(isA<MyGroupEmpty>()));

      await bloc.close();
    });

    test('refresh: gagal jaringan → grup lama dipertahankan', () async {
      final repo = _SwitchableGetMyGroupRepo()..myGroup = sampleGroup();
      final bloc = buildBloc(repo);

      bloc.add(const LoadMyGroup());
      await expectLater(bloc.stream, emitsThrough(isA<MyGroupLoaded>()));

      repo.error = const ServerException(
        message: 'Jaringan tidak tersedia.',
        code: 'NETWORK_ERROR',
        statusCode: 503,
      );
      bloc.add(const RefreshMyGroup());

      // Kegagalan non-grup-hilang tetap mempertahankan grup agar layar tak
      // mendadak kosong.
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<MyGroupFailure>()
              .having((s) => s.code, 'kode', 'NETWORK_ERROR')
              .having((s) => s.group, 'grup dipertahankan', isNotNull),
        ),
      );

      await bloc.close();
    });
    test('seed → MyGroupLoaded langsung dari grup pemanggil', () async {
      final bloc = buildBloc(FakeKhatamGroupRepository());
      final seeded = sampleGroup(name: 'Baru Dibuat', isStarted: false);

      bloc.add(SeedMyGroup(seeded));

      await expectLater(
        bloc.stream,
        emits(
          isA<MyGroupLoaded>()
              .having((s) => s.group.name, 'nama', 'Baru Dibuat')
              .having((s) => s.group.isStarted, 'isStarted', false),
        ),
      );

      await bloc.close();
    });
  });
}

/// Repo yang selalu gagal pada `getMyGroup` untuk menguji jalur Failure.
class _FailingGetMyGroupRepo extends FakeKhatamGroupRepository {
  @override
  Future<Never> getMyGroup() async {
    throw const ServerException(
      message: 'Jaringan tidak tersedia.',
      code: 'NETWORK_ERROR',
      statusCode: 503,
    );
  }
}

/// Repo yang `getMyGroup`-nya bisa dibuat gagal di tengah tes (untuk menguji
/// refresh setelah grup termuat).
class _SwitchableGetMyGroupRepo extends FakeKhatamGroupRepository {
  Object? error;

  @override
  Future<KhatamGroup?> getMyGroup() async {
    final e = error;
    if (e != null) throw e;
    return myGroup;
  }
}

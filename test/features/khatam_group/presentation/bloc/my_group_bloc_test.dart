import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/create_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_my_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/join_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/leave_group_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/my_group/my_group_bloc.dart';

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
            'Pembagian porsi diperbarui.',
          ),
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

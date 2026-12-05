import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/group_invitation_use_cases.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/invitations/group_invitations_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/l10n/khatam_group_labels.dart';

import 'fakes/fake_khatam_group_repository.dart';

GroupInvitationsBloc buildBloc(FakeKhatamGroupRepository repo) =>
    GroupInvitationsBloc(
      GetMyInvitationsUseCase(repo),
      AcceptGroupInvitationUseCase(repo),
      RejectGroupInvitationUseCase(repo),
    );

void main() {
  group('GroupInvitationsBloc', () {
    test('load ok → status loaded + daftar undangan', () async {
      final repo = FakeKhatamGroupRepository()
        ..invitations = [sampleInvitation()];
      final bloc = buildBloc(repo);

      bloc.add(const LoadInvitations());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.status,
            'status',
            GroupInvitationsStatus.loaded,
          ),
        ),
      );
      expect(bloc.state.invitations.length, 1);
      expect(bloc.state.invitations.first.groupName, 'Khatam Keluarga');

      await bloc.close();
    });

    test('load kosong → status loaded + daftar kosong', () async {
      final bloc = buildBloc(FakeKhatamGroupRepository());

      bloc.add(const LoadInvitations());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>()
              .having((s) => s.status, 'status', GroupInvitationsStatus.loaded)
              .having((s) => s.invitations, 'undangan', isEmpty),
        ),
      );

      await bloc.close();
    });

    test('load gagal → status error + errorMessage', () async {
      final repo = FakeKhatamGroupRepository()
        ..invitationsError = const ServerException(
          message: 'Jaringan tidak tersedia.',
          code: 'NETWORK_ERROR',
          statusCode: 503,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadInvitations());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.status,
            'status',
            GroupInvitationsStatus.error,
          ),
        ),
      );
      expect(bloc.state.errorMessage, KhatamGroupMessage.networkError);

      await bloc.close();
    });

    test('accept sukses → baris hilang, acceptedGroup terisi, pesan', () async {
      final repo = FakeKhatamGroupRepository()
        ..invitations = [
          sampleInvitation(groupId: 'grp-1'),
          sampleInvitation(groupId: 'grp-2', groupName: 'Khatam Lain'),
        ];
      final bloc = buildBloc(repo);

      bloc.add(const LoadInvitations());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.invitations.length,
            'jumlah undangan',
            2,
          ),
        ),
      );

      bloc.add(const AcceptInvitation('grp-1'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.acceptedGroup,
            'grup diterima',
            isNotNull,
          ),
        ),
      );

      expect(bloc.state.invitations.length, 1);
      expect(bloc.state.invitations.first.groupId, 'grp-2');
      expect(bloc.state.message, KhatamGroupMessage.invitationAccepted);
      expect(repo.lastAcceptedGroupId, 'grp-1');

      await bloc.close();
    });

    test('accept GROUP_FULL → errorMessage "Grup sudah penuh."', () async {
      final repo = FakeKhatamGroupRepository()
        ..invitations = [sampleInvitation(groupId: 'grp-1')]
        ..acceptInvitationError = const ServerException(
          message: 'Group is full.',
          code: 'GROUP_FULL',
          statusCode: 409,
        );
      final bloc = buildBloc(repo);

      bloc.add(const LoadInvitations());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.invitations.length,
            'jumlah undangan',
            1,
          ),
        ),
      );

      bloc.add(const AcceptInvitation('grp-1'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.errorMessage,
            'pesan error',
            KhatamGroupMessage.groupFull,
          ),
        ),
      );
      // Baris tetap ada karena Terima gagal.
      expect(bloc.state.invitations.length, 1);
      expect(bloc.state.acceptedGroup, isNull);

      await bloc.close();
    });

    test('accept ALREADY_IN_ACTIVE_GROUP → errorMessage khusus', () async {
      final repo = FakeKhatamGroupRepository()
        ..acceptInvitationError = const ServerException(
          message: 'Already in an active group.',
          code: 'ALREADY_IN_ACTIVE_GROUP',
          statusCode: 409,
        );
      final bloc = buildBloc(repo);

      bloc.add(const AcceptInvitation('grp-1'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.errorMessage,
            'pesan error',
            KhatamGroupMessage.alreadyInActiveGroup,
          ),
        ),
      );

      await bloc.close();
    });

    test('reject sukses → baris hilang + pesan', () async {
      final repo = FakeKhatamGroupRepository()
        ..invitations = [
          sampleInvitation(groupId: 'grp-1'),
          sampleInvitation(groupId: 'grp-2', groupName: 'Khatam Lain'),
        ];
      final bloc = buildBloc(repo);

      bloc.add(const LoadInvitations());
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.invitations.length,
            'jumlah undangan',
            2,
          ),
        ),
      );

      bloc.add(const RejectInvitation('grp-2'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<GroupInvitationsState>().having(
            (s) => s.message,
            'pesan',
            KhatamGroupMessage.invitationRejected,
          ),
        ),
      );

      expect(bloc.state.invitations.length, 1);
      expect(bloc.state.invitations.first.groupId, 'grp-1');
      expect(repo.lastRejectedGroupId, 'grp-2');

      await bloc.close();
    });
  });
}

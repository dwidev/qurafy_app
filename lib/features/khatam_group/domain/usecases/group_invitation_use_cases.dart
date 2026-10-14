import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/group_invitation.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

/// Undangan pending untuk pemanggil (`docs/api-contract.md` §3.20.19).
@injectable
class GetMyInvitationsUseCase extends UseCase<List<GroupInvitation>, NoParams> {
  final KhatamGroupRepository _repository;

  const GetMyInvitationsUseCase(this._repository);

  @override
  Future<List<GroupInvitation>> processCall(NoParams params) =>
      _repository.getMyInvitations();
}

/// Terima undangan pending — grup kini muncul sebagai grup aktif.
@injectable
class AcceptGroupInvitationUseCase extends UseCase<KhatamGroup, String> {
  final KhatamGroupRepository _repository;

  const AcceptGroupInvitationUseCase(this._repository);

  @override
  Future<KhatamGroup> processCall(String groupId) =>
      _repository.acceptGroupInvitation(groupId);
}

/// Tolak undangan pending.
@injectable
class RejectGroupInvitationUseCase extends UseCase<void, String> {
  final KhatamGroupRepository _repository;

  const RejectGroupInvitationUseCase(this._repository);

  @override
  Future<void> processCall(String groupId) =>
      _repository.rejectGroupInvitation(groupId);
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/group_invite.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class GetGroupInviteUseCase extends UseCase<GroupInvite, String> {
  final KhatamGroupRepository _repository;

  const GetGroupInviteUseCase(this._repository);

  @override
  Future<GroupInvite> processCall(String groupId) =>
      _repository.getGroupInvite(groupId);
}

@injectable
class CloseGroupInviteUseCase extends UseCase<GroupInvite, String> {
  final KhatamGroupRepository _repository;

  const CloseGroupInviteUseCase(this._repository);

  @override
  Future<GroupInvite> processCall(String groupId) =>
      _repository.closeGroupInvite(groupId);
}

@injectable
class ReopenGroupInviteUseCase extends UseCase<GroupInvite, String> {
  final KhatamGroupRepository _repository;

  const ReopenGroupInviteUseCase(this._repository);

  @override
  Future<GroupInvite> processCall(String groupId) =>
      _repository.reopenGroupInvite(groupId);
}

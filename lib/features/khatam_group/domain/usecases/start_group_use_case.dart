import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter mulai grup (`docs/api-contract.md` §3.20.5).
class StartGroupParams extends Equatable {
  final String groupId;

  /// Memaksa start meski masih ada anggota `pending` (mereka dihapus permanen
  /// oleh server). Tanpa ini, server menolak dengan `409 GROUP_MEMBERS_PENDING`.
  final bool force;

  const StartGroupParams({required this.groupId, this.force = false});

  @override
  List<Object?> get props => [groupId, force];
}

@injectable
class StartGroupUseCase extends UseCase<KhatamGroup, StartGroupParams> {
  final KhatamGroupRepository _repository;

  const StartGroupUseCase(this._repository);

  @override
  Future<KhatamGroup> processCall(StartGroupParams params) =>
      _repository.startGroup(params.groupId, force: params.force);
}

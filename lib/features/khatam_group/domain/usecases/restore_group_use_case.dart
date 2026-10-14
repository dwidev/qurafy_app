import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class RestoreGroupUseCase extends UseCase<KhatamGroup, String> {
  final KhatamGroupRepository _repository;

  const RestoreGroupUseCase(this._repository);

  @override
  Future<KhatamGroup> processCall(String groupId) =>
      _repository.restoreGroup(groupId);
}

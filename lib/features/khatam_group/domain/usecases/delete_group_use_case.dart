import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class DeleteGroupUseCase extends UseCase<void, String> {
  final KhatamGroupRepository _repository;

  const DeleteGroupUseCase(this._repository);

  @override
  Future<void> processCall(String groupId) => _repository.deleteGroup(groupId);
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class StartGroupUseCase extends UseCase<KhatamGroup, String> {
  final KhatamGroupRepository _repository;

  const StartGroupUseCase(this._repository);

  @override
  Future<KhatamGroup> processCall(String groupId) =>
      _repository.startGroup(groupId);
}

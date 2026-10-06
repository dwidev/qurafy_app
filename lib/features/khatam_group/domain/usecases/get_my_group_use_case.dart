import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class GetMyGroupUseCase extends UseCase<KhatamGroup?, NoParams> {
  final KhatamGroupRepository _repository;

  const GetMyGroupUseCase(this._repository);

  @override
  Future<KhatamGroup?> processCall(NoParams params) => _repository.getMyGroup();
}

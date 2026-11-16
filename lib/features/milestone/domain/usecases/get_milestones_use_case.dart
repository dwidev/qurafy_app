import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/milestone_progress.dart';
import '../repositories/milestone_repository.dart';

@injectable
class GetMilestonesUseCase extends UseCase<MilestoneProgress, NoParams> {
  final MilestoneRepository _repository;

  const GetMilestonesUseCase(this._repository);

  @override
  Future<MilestoneProgress> processCall(NoParams params) {
    return _repository.getMilestones();
  }
}

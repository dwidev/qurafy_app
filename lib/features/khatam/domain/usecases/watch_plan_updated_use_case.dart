import 'package:injectable/injectable.dart';

import '../entities/khatam_plan.dart';
import '../repositories/khatam_repository.dart';

@injectable
class WatchPlanUpdatedUseCase {
  final KhatamRepository _repository;

  const WatchPlanUpdatedUseCase(this._repository);

  Stream<KhatamPlan> call() => _repository.onPlanUpdated;
}

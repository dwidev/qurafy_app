import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_plan.dart';
import '../entities/khatam_progress.dart';
import '../entities/khatam_schedule.dart';
import '../repositories/khatam_repository.dart';

@injectable
class GetActiveKhatamPlanUseCase
    extends
        UseCase<
          ({
            KhatamPlan plan,
            KhatamSchedule? currentSchedule,
            KhatamProgress? progress,
          })?,
          bool
        > {
  final KhatamRepository _repository;

  const GetActiveKhatamPlanUseCase(this._repository);

  @override
  Future<
    ({
      KhatamPlan plan,
      KhatamSchedule? currentSchedule,
      KhatamProgress? progress,
    })?
  >
  processCall(bool forceRefresh) async {
    return _repository.getActivePlan(forceRefresh: forceRefresh);
  }
}

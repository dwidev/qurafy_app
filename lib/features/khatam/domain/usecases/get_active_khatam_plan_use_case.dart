import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_overview.dart';
import '../entities/khatam_plan.dart';
import '../entities/khatam_schedule.dart';
import '../repositories/khatam_repository.dart';

@injectable
class GetActiveKhatamPlanUseCase
    extends
        UseCase<
          ({
            KhatamPlan plan,
            KhatamSchedule? currentSchedule,
            KhatamOverview? overview,
          })?,
          NoParams
        > {
  final KhatamRepository _repository;

  const GetActiveKhatamPlanUseCase(this._repository);

  @override
  Future<
    ({
      KhatamPlan plan,
      KhatamSchedule? currentSchedule,
      KhatamOverview? overview,
    })?
  >
  processCall(NoParams params) async {
    return _repository.getActivePlan();
  }
}

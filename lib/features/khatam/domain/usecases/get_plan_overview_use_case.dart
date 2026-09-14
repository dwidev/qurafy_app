import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_overview.dart';
import '../repositories/khatam_repository.dart';

@injectable
class GetPlanOverviewUseCase extends UseCase<KhatamOverview, String?> {
  final KhatamRepository _repository;

  const GetPlanOverviewUseCase(this._repository);

  @override
  Future<KhatamOverview> processCall(String? planId) {
    return _repository.getPlanOverview(planId: planId);
  }
}

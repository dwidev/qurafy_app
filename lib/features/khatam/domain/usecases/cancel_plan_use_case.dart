import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_repository.dart';

@injectable
class CancelPlanUseCase extends UseCase<void, String> {
  final KhatamRepository _repository;

  const CancelPlanUseCase(this._repository);

  @override
  Future<void> processCall(String planId) {
    return _repository.cancelPlan(planId);
  }
}

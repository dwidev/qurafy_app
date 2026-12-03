import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_plan.dart';
import '../repositories/khatam_repository.dart';

class RegeneratePlanParams {
  final String planId;
  final String targetDate;
  final String operation;

  const RegeneratePlanParams({
    required this.planId,
    required this.targetDate,
    required this.operation,
  });
}

@injectable
class RegeneratePlanUseCase extends UseCase<KhatamPlan, RegeneratePlanParams> {
  final KhatamRepository _repository;

  const RegeneratePlanUseCase(this._repository);

  @override
  Future<KhatamPlan> processCall(RegeneratePlanParams params) {
    if (params.targetDate.trim().isEmpty) {
      throw const ServerException(
        message: 'Target tanggal baru tidak boleh kosong.',
        code: 'KHATAM_TARGET_DATE_REQUIRED',
      );
    }
    return _repository.regeneratePlan(
      params.planId,
      params.targetDate,
      params.operation,
    );
  }
}

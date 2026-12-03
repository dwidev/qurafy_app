import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/resume_result.dart';
import '../repositories/khatam_repository.dart';

@injectable
class ResumePlanUseCase extends UseCase<ResumeResult, ResumePlanParams> {
  final KhatamRepository _repository;

  const ResumePlanUseCase(this._repository);

  @override
  Future<ResumeResult> processCall(ResumePlanParams params) {
    if (params.planId.trim().isEmpty) {
      throw const ServerException(
        message: 'Rencana khatam tidak ditemukan.',
        code: 'KHATAM_PLAN_NOT_FOUND',
      );
    }

    return _repository.resumePlan(params);
  }
}

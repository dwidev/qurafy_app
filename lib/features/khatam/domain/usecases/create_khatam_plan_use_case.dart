import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_plan.dart';
import '../entities/khatam_schedule.dart';
import '../entities/plan_created_notification.dart';
import '../repositories/khatam_repository.dart';

@injectable
class CreateKhatamPlanUseCase
    extends
        UseCase<
          ({
            KhatamPlan plan,
            List<KhatamSchedule> schedules,
            PlanCreatedNotification? firstPlanNotification,
          }),
          CreatePlanParams
        > {
  final KhatamRepository _repository;

  const CreateKhatamPlanUseCase(this._repository);

  @override
  Future<
    ({
      KhatamPlan plan,
      List<KhatamSchedule> schedules,
      PlanCreatedNotification? firstPlanNotification,
    })
  >
  processCall(CreatePlanParams params) async {
    if (params.name.trim().isEmpty) {
      throw const ServerException(
        message: 'Nama target khatam tidak boleh kosong.',
        code: 'KHATAM_NAME_REQUIRED',
      );
    }
    if (params.startDate.trim().isEmpty || params.targetDate.trim().isEmpty) {
      throw const ServerException(
        message: 'Tanggal mulai dan target harus diisi.',
        code: 'KHATAM_DATE_REQUIRED',
      );
    }
    return _repository.createPlan(params);
  }
}

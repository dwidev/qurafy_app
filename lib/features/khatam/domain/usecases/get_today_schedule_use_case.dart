import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_schedule.dart';
import '../repositories/khatam_repository.dart';

@injectable
class GetTodayScheduleUseCase extends UseCase<KhatamSchedule?, NoParams> {
  final KhatamRepository _repository;

  const GetTodayScheduleUseCase(this._repository);

  @override
  Future<KhatamSchedule?> processCall(NoParams params) {
    return _repository.getTodaySchedule();
  }
}

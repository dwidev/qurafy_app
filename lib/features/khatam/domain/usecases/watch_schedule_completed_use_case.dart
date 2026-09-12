import 'package:injectable/injectable.dart';

import '../entities/complete_schedule_result.dart';
import '../repositories/khatam_repository.dart';

@injectable
class WatchScheduleCompletedUseCase {
  final KhatamRepository _repository;

  const WatchScheduleCompletedUseCase(this._repository);

  Stream<CompleteScheduleResult> call() {
    return _repository.onScheduleCompleted;
  }
}

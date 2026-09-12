import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/reading_session.dart';
import '../repositories/khatam_repository.dart';

@injectable
class GetScheduleSessionsUseCase extends UseCase<List<ReadingSession>, String> {
  final KhatamRepository _repository;

  const GetScheduleSessionsUseCase(this._repository);

  @override
  Future<List<ReadingSession>> processCall(String scheduleId) {
    return _repository.getScheduleSessions(scheduleId);
  }
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/schedule_verses.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetScheduleVersesUseCase extends UseCase<ScheduleVerses, String> {
  final QuranRepository _repository;

  const GetScheduleVersesUseCase(this._repository);

  @override
  Future<ScheduleVerses> processCall(String scheduleId) {
    return _repository.getScheduleVerses(scheduleId);
  }
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/verse.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetScheduleVersesUseCase extends UseCase<List<Verse>, String> {
  final QuranRepository _repository;

  const GetScheduleVersesUseCase(this._repository);

  @override
  Future<List<Verse>> processCall(String scheduleId) {
    return _repository.getScheduleVerses(scheduleId);
  }
}

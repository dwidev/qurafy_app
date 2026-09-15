import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/schedule_verses.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetScheduleVersesUseCase
    extends UseCase<ScheduleVerses, GetScheduleVersesParams> {
  final QuranRepository _repository;

  const GetScheduleVersesUseCase(this._repository);

  @override
  Future<ScheduleVerses> processCall(GetScheduleVersesParams params) {
    return _repository.getScheduleVerses(
      params.scheduleId,
      recitationId: params.recitationId,
    );
  }
}

class GetScheduleVersesParams extends Equatable {
  final String scheduleId;
  final int? recitationId;

  const GetScheduleVersesParams({required this.scheduleId, this.recitationId});

  @override
  List<Object?> get props => [scheduleId, recitationId];
}

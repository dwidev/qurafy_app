import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/complete_schedule_result.dart';
import '../repositories/khatam_repository.dart';

@injectable
class CompleteScheduleUseCase
    extends UseCase<CompleteScheduleResult, CompleteScheduleParams> {
  final KhatamRepository _repository;

  const CompleteScheduleUseCase(this._repository);

  @override
  Future<CompleteScheduleResult> processCall(
    CompleteScheduleParams params,
  ) async {
    final page = params.endPosition.page ?? 0;
    if (page < 1 || page > 604) {
      throw const ServerException(
        message: 'Halaman batas akhir tidak valid (1-604).',
      );
    }
    return _repository.completeSchedule(params);
  }
}

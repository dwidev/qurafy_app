import 'package:injectable/injectable.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_repository.dart';

@injectable
class CompleteScheduleUseCase extends UseCase<void, CompleteScheduleParams> {
  final KhatamRepository _repository;

  const CompleteScheduleUseCase(this._repository);

  @override
  Future<void> processCall(CompleteScheduleParams params) async {
    if (params.endPosition.page < 1 || params.endPosition.page > 604) {
      throw const ServerException(
        message: 'Halaman batas akhir tidak valid (1-604).',
      );
    }
    return _repository.completeSchedule(params);
  }
}

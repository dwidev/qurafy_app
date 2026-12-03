import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/reader/reading_session_limits.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/reading_session.dart';
import '../repositories/khatam_repository.dart';

@injectable
class CreateReadingSessionUseCase
    extends UseCase<ReadingSession, CreateReadingSessionParams> {
  final KhatamRepository _repository;

  const CreateReadingSessionUseCase(this._repository);

  @override
  Future<ReadingSession> processCall(CreateReadingSessionParams params) {
    if (params.durationSeconds < minReadingSessionSeconds) {
      throw const ServerException(
        message: minReadingSessionMessage,
        code: 'KHATAM_SESSION_TOO_SHORT',
      );
    }

    return _repository.createReadingSession(params);
  }
}

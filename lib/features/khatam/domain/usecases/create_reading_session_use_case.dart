import 'package:injectable/injectable.dart';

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
    return _repository.createReadingSession(params);
  }
}

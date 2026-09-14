import 'package:injectable/injectable.dart';

import '../entities/reading_session.dart';
import '../repositories/khatam_repository.dart';

@injectable
class WatchSessionCreatedUseCase {
  final KhatamRepository _repository;

  const WatchSessionCreatedUseCase(this._repository);

  Stream<ReadingSession> call() {
    return _repository.onSessionCreated;
  }
}

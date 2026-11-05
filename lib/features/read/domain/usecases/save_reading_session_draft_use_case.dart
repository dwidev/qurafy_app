import 'package:injectable/injectable.dart';

import '../../../../core/reader/reading_session_draft.dart';
import '../../../../core/reader/reading_session_draft_repository.dart';
import '../../../../core/usecase/usecase.dart';

/// Menyimpan snapshot sesi baca untuk recovery.
@injectable
class SaveReadingSessionDraftUseCase
    extends UseCase<void, ReadingSessionDraft> {
  final ReadingSessionDraftRepository _repository;

  const SaveReadingSessionDraftUseCase(this._repository);

  @override
  Future<void> processCall(ReadingSessionDraft params) {
    return _repository.save(params);
  }
}

import 'package:injectable/injectable.dart';

import '../../../../core/reader/reading_session_draft.dart';
import '../../../../core/reader/reading_session_draft_repository.dart';
import '../../../../core/usecase/usecase.dart';

/// Membaca snapshot sesi baca tersimpan, atau `null` bila tidak ada/rusak.
@injectable
class LoadReadingSessionDraftUseCase
    extends UseCase<ReadingSessionDraft?, NoParams> {
  final ReadingSessionDraftRepository _repository;

  const LoadReadingSessionDraftUseCase(this._repository);

  @override
  Future<ReadingSessionDraft?> processCall(NoParams params) {
    return _repository.load();
  }
}

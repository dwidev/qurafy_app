import 'package:injectable/injectable.dart';

import '../../../../core/reader/reading_session_draft_repository.dart';
import '../../../../core/usecase/usecase.dart';

/// Menghapus snapshot sesi baca tersimpan (saat selesai / dibatalkan).
@injectable
class ClearReadingSessionDraftUseCase extends UseCase<void, NoParams> {
  final ReadingSessionDraftRepository _repository;

  const ClearReadingSessionDraftUseCase(this._repository);

  @override
  Future<void> processCall(NoParams params) {
    return _repository.clear();
  }
}

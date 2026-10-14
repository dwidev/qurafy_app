import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group_reading_session.dart';
import '../repositories/khatam_group_repository.dart';

/// `GET /groups/{id}/relay-slots/{slotId}/sessions` — daftar sesi baca pada
/// sebuah porsi giliran (`docs/api-contract.md` §3.20.7).
@injectable
class GetGroupReadingSessionsUseCase
    extends UseCase<List<KhatamGroupReadingSession>, String> {
  final KhatamGroupRepository _repository;

  const GetGroupReadingSessionsUseCase(this._repository);

  @override
  Future<List<KhatamGroupReadingSession>> processCall(String groupId) =>
      _repository.getGroupReadingSessions(groupId);
}

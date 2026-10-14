import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_group_repository.dart';

/// Bangun ulang papan giliran "besok ke depan" (host) — §3.20.6b.
///
/// Mengembalikan [GroupDetail] terbaru (§3.20.3) supaya klien bisa menyegarkan
/// papan tanpa `GET /groups/{id}` tambahan. Porsi besok+ berstatus `taken`
/// ikut dibangun ulang — tak ada kasus penolakan `RELAY_REGENERATE_BLOCKED`.
@injectable
class RegenerateGroupRelaySlotsUseCase extends UseCase<GroupDetail, String> {
  final KhatamGroupRepository _repository;

  const RegenerateGroupRelaySlotsUseCase(this._repository);

  @override
  Future<GroupDetail> processCall(String groupId) =>
      _repository.regenerateGroupRelaySlots(groupId);
}

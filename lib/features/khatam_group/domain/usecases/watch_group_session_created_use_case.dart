import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/group_session_created_result.dart';
import '../repositories/khatam_group_repository.dart';

/// Kabar realtime: sesi baca giliran Estafet baru saja dicatat di server
/// (`docs/api-contract.md` §3.20.6 `onGroupSessionCreated`).
///
/// Mengembalikan `Stream` mentah, selaras dengan `WatchSessionCreatedUseCase`
/// khatam pribadi — kegagalan baca sudah ditangani di sisi langganan.
@injectable
class WatchGroupSessionCreatedUseCase {
  final KhatamGroupRepository _repository;

  const WatchGroupSessionCreatedUseCase(this._repository);

  Stream<GroupSessionCreatedResult> call([_ = const NoParams()]) =>
      _repository.onGroupSessionCreated;
}

import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/reader/reading_session_limits.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/group_session_created_result.dart';
import '../repositories/khatam_group_repository.dart';

/// `POST /groups/{id}/relay-slots/{slotId}/sessions` — catat sesi baca giliran
/// Estafet (`docs/api-contract.md` §3.20.6).
///
/// Mengembalikan [GroupSessionCreatedResult] yang membawa slot terbarui dan
/// progres kolektif baru; pembaruan slot dapat ditampung langsung oleh
/// `GroupDetailBloc`, sementara progres kolektif memicu refresh
/// `GroupAnalyticsBloc` lewat [WatchGroupSessionCreatedUseCase].
@injectable
class CreateGroupReadingSessionUseCase
    extends
        UseCase<GroupSessionCreatedResult, CreateGroupReadingSessionParams> {
  final KhatamGroupRepository _repository;

  const CreateGroupReadingSessionUseCase(this._repository);

  /// Menolak durasi di bawah ambang. Pesan sengaja kosong: presentation
  /// memetakan [ServerException.code] ke copy sesuai bahasa aktif.
  @override
  Future<GroupSessionCreatedResult> processCall(
    CreateGroupReadingSessionParams params,
  ) {
    if (params.durationSeconds < minReadingSessionSeconds) {
      throw const ServerException(message: '', code: 'GROUP_SESSION_TOO_SHORT');
    }

    return _repository.createGroupReadingSession(params);
  }
}

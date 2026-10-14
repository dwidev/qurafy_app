import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter mulai grup (`docs/api-contract.md` §3.20.5).
class StartGroupParams extends Equatable {
  final String groupId;

  /// Memaksa start meski masih ada anggota `pending` (mereka dihapus permanen
  /// oleh server). Tanpa ini, server menolak dengan `409 GROUP_MEMBERS_PENDING`.
  final bool force;

  /// Buka kunci grup **berjadwal** & mulai sekarang, lebih awal dari
  /// `startDate` (server menggeser `start_date` ke hari ini). Diperlukan setelah
  /// `409 GROUP_START_LOCKED`; diabaikan bila grup tak terkunci. Saling bebas
  /// dengan [force] (§3.20.5).
  final bool startNow;

  const StartGroupParams({
    required this.groupId,
    this.force = false,
    this.startNow = false,
  });

  @override
  List<Object?> get props => [groupId, force, startNow];
}

@injectable
class StartGroupUseCase extends UseCase<KhatamGroup, StartGroupParams> {
  final KhatamGroupRepository _repository;

  const StartGroupUseCase(this._repository);

  @override
  Future<KhatamGroup> processCall(StartGroupParams params) =>
      _repository.startGroup(
        params.groupId,
        force: params.force,
        startNow: params.startNow,
      );
}

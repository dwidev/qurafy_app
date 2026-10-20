import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter papan giliran penuh (`docs/api-contract.md` §3.20.4).
class GetGroupRelaySlotsParams extends Equatable {
  final String groupId;
  final int page;
  final int limit;

  /// `scheduled` | `taken` | `done` | `missed` | `open` | `all`.
  final String status;

  /// `YYYY-MM-DD`, lompat ke satu hari tertentu.
  final String? date;

  /// `true` = hanya giliran yang masih dipegang pemanggil (§3.20.4 `mine`).
  final bool mine;

  /// `oldest` (terlama → terbaru) | `newest` (terbaru → terlama).
  final String sort;

  const GetGroupRelaySlotsParams({
    required this.groupId,
    this.page = 1,
    this.limit = 20,
    this.status = 'all',
    this.date,
    this.mine = false,
    this.sort = 'oldest',
  });

  @override
  List<Object?> get props => [groupId, page, limit, status, date, mine, sort];
}

@injectable
class GetGroupRelaySlotsUseCase
    extends UseCase<RelaySlotPage, GetGroupRelaySlotsParams> {
  final KhatamGroupRepository _repository;

  const GetGroupRelaySlotsUseCase(this._repository);

  @override
  Future<RelaySlotPage> processCall(GetGroupRelaySlotsParams params) {
    return _repository.getGroupRelaySlots(
      params.groupId,
      page: params.page,
      limit: params.limit,
      status: params.status,
      date: params.date,
      mine: params.mine,
      sort: params.sort,
    );
  }
}

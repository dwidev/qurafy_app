import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_relay_slot.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter ambil porsi (`docs/api-contract.md` §3.20.6).
class TakeRelaySlotParams extends Equatable {
  final String groupId;
  final String slotId;

  const TakeRelaySlotParams({required this.groupId, required this.slotId});

  @override
  List<Object?> get props => [groupId, slotId];
}

@injectable
class TakeRelaySlotUseCase
    extends UseCase<KhatamRelaySlot, TakeRelaySlotParams> {
  final KhatamGroupRepository _repository;

  const TakeRelaySlotUseCase(this._repository);

  @override
  Future<KhatamRelaySlot> processCall(TakeRelaySlotParams params) =>
      _repository.takeRelaySlot(params.groupId, params.slotId);
}

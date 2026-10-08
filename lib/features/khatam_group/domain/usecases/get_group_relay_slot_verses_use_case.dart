import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../quran/domain/repositories/quran_repository.dart';
import '../entities/group_relay_slot_verses.dart';

@injectable
class GetGroupRelaySlotVersesUseCase
    extends UseCase<GroupRelaySlotVerses, GetGroupRelaySlotVersesParams> {
  final QuranRepository _quranRepository;

  const GetGroupRelaySlotVersesUseCase(this._quranRepository);

  @override
  Future<GroupRelaySlotVerses> processCall(
    GetGroupRelaySlotVersesParams params,
  ) {
    return _quranRepository.getRelaySlotVerses(
      params.groupId,
      params.slotId,
      recitationId: params.recitationId,
    );
  }
}

class GetGroupRelaySlotVersesParams extends Equatable {
  final String groupId;
  final String slotId;
  final int? recitationId;

  const GetGroupRelaySlotVersesParams({
    required this.groupId,
    required this.slotId,
    this.recitationId,
  });

  @override
  List<Object?> get props => [groupId, slotId, recitationId];
}

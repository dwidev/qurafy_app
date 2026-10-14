import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group_archive_summary.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class GetGroupHistoryUseCase
    extends UseCase<List<KhatamGroupArchiveSummary>, NoParams> {
  final KhatamGroupRepository _repository;

  const GetGroupHistoryUseCase(this._repository);

  @override
  Future<List<KhatamGroupArchiveSummary>> processCall(NoParams params) =>
      _repository.getGroupHistory();
}

@injectable
class GetGroupHistoryDetailUseCase extends UseCase<GroupHistoryDetail, String> {
  final KhatamGroupRepository _repository;

  const GetGroupHistoryDetailUseCase(this._repository);

  @override
  Future<GroupHistoryDetail> processCall(String groupId) =>
      _repository.getGroupHistoryDetail(groupId);
}

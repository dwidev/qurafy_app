import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group_analytics.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class GetGroupAnalyticsUseCase extends UseCase<KhatamGroupAnalytics, String> {
  final KhatamGroupRepository _repository;

  const GetGroupAnalyticsUseCase(this._repository);

  @override
  Future<KhatamGroupAnalytics> processCall(String groupId) =>
      _repository.getGroupAnalytics(groupId);
}

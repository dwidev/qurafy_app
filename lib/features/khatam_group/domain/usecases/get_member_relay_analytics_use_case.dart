import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group_analytics.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter rincian bacaan satu anggota (`docs/api-contract.md` §3.20.14).
class GetMemberRelayAnalyticsParams extends Equatable {
  final String groupId;
  final String userId;

  const GetMemberRelayAnalyticsParams({
    required this.groupId,
    required this.userId,
  });

  @override
  List<Object?> get props => [groupId, userId];
}

@injectable
class GetMemberRelayAnalyticsUseCase
    extends UseCase<KhatamMemberRelayAnalytics, GetMemberRelayAnalyticsParams> {
  final KhatamGroupRepository _repository;

  const GetMemberRelayAnalyticsUseCase(this._repository);

  @override
  Future<KhatamMemberRelayAnalytics> processCall(
    GetMemberRelayAnalyticsParams params,
  ) {
    return _repository.getMemberRelayAnalytics(params.groupId, params.userId);
  }
}

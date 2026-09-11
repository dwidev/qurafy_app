import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_overview.dart';
import '../repositories/khatam_repository.dart';

class GetPlanOverviewParams extends Equatable {
  final String planId;
  final bool forceRefresh;

  const GetPlanOverviewParams(this.planId, {this.forceRefresh = false});

  @override
  List<Object?> get props => [planId, forceRefresh];
}

@injectable
class GetPlanOverviewUseCase
    extends UseCase<KhatamOverview, GetPlanOverviewParams> {
  final KhatamRepository _repository;

  const GetPlanOverviewUseCase(this._repository);

  @override
  Future<KhatamOverview> processCall(GetPlanOverviewParams params) {
    return _repository.getPlanOverview(
      params.planId,
      forceRefresh: params.forceRefresh,
    );
  }
}

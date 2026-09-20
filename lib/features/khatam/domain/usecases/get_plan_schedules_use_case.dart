import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_schedules_pagination.dart';
import '../repositories/khatam_repository.dart';

class GetPlanSchedulesParams extends Equatable {
  final String planId;
  final int page;
  final int limit;
  final String status;

  const GetPlanSchedulesParams({
    required this.planId,
    this.page = 1,
    this.limit = 10,
    this.status = 'all',
  });

  @override
  List<Object?> get props => [planId, page, limit, status];
}

@injectable
class GetPlanSchedulesUseCase
    extends UseCase<KhatamSchedulesPagination, GetPlanSchedulesParams> {
  final KhatamRepository _repository;

  const GetPlanSchedulesUseCase(this._repository);

  @override
  Future<KhatamSchedulesPagination> processCall(GetPlanSchedulesParams params) {
    return _repository.getPlanSchedules(
      params.planId,
      page: params.page,
      limit: params.limit,
      status: params.status,
    );
  }
}

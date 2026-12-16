import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/haid_pause.dart';
import '../repositories/haid_repository.dart';

class EndHaidPeriodParams extends Equatable {
  final String id;
  final DateTime endedOn;
  final HaidPlanAdjustment planAdjustment;

  const EndHaidPeriodParams({
    required this.id,
    required this.endedOn,
    required this.planAdjustment,
  });

  @override
  List<Object?> get props => [id, endedOn, planAdjustment];
}

@injectable
class EndHaidPeriodUseCase extends UseCase<HaidEndResult, EndHaidPeriodParams> {
  final HaidRepository _repository;

  const EndHaidPeriodUseCase(this._repository);

  @override
  Future<HaidEndResult> processCall(EndHaidPeriodParams params) {
    return _repository.endPeriod(
      id: params.id,
      endedOn: params.endedOn,
      planAdjustment: params.planAdjustment,
    );
  }
}

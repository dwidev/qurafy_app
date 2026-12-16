import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/haid_period.dart';
import '../repositories/haid_repository.dart';

class UpdateHaidPeriodParams extends Equatable {
  final String id;
  final DateTime? startedOn;
  final DateTime? endedOn;
  final String? note;

  const UpdateHaidPeriodParams({
    required this.id,
    this.startedOn,
    this.endedOn,
    this.note,
  });

  @override
  List<Object?> get props => [id, startedOn, endedOn, note];
}

@injectable
class UpdateHaidPeriodUseCase
    extends UseCase<HaidPeriod, UpdateHaidPeriodParams> {
  final HaidRepository _repository;

  const UpdateHaidPeriodUseCase(this._repository);

  @override
  Future<HaidPeriod> processCall(UpdateHaidPeriodParams params) {
    return _repository.updatePeriod(
      params.id,
      startedOn: params.startedOn,
      endedOn: params.endedOn,
      note: params.note,
    );
  }
}

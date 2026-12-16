import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/haid_period.dart';
import '../repositories/haid_repository.dart';

class CreateHaidPeriodParams extends Equatable {
  final DateTime startedOn;
  final DateTime? endedOn;
  final String? note;

  const CreateHaidPeriodParams({
    required this.startedOn,
    this.endedOn,
    this.note,
  });

  @override
  List<Object?> get props => [startedOn, endedOn, note];
}

@injectable
class CreateHaidPeriodUseCase
    extends UseCase<HaidPeriod, CreateHaidPeriodParams> {
  final HaidRepository _repository;

  const CreateHaidPeriodUseCase(this._repository);

  @override
  Future<HaidPeriod> processCall(CreateHaidPeriodParams params) {
    return _repository.createPeriod(
      startedOn: params.startedOn,
      endedOn: params.endedOn,
      note: params.note,
    );
  }
}

import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/haid_repository.dart';

class DeleteHaidPeriodParams extends Equatable {
  final String id;

  const DeleteHaidPeriodParams({required this.id});

  @override
  List<Object?> get props => [id];
}

@injectable
class DeleteHaidPeriodUseCase extends UseCase<void, DeleteHaidPeriodParams> {
  final HaidRepository _repository;

  const DeleteHaidPeriodUseCase(this._repository);

  @override
  Future<void> processCall(DeleteHaidPeriodParams params) {
    return _repository.deletePeriod(params.id);
  }
}

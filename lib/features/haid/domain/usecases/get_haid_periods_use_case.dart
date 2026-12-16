import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/haid_period.dart';
import '../repositories/haid_repository.dart';

@injectable
class GetHaidPeriodsUseCase extends UseCase<List<HaidPeriod>, NoParams> {
  final HaidRepository _repository;

  const GetHaidPeriodsUseCase(this._repository);

  @override
  Future<List<HaidPeriod>> processCall(NoParams params) {
    return _repository.getPeriods();
  }
}

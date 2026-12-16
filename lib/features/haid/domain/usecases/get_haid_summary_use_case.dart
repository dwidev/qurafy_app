import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/haid_summary.dart';
import '../repositories/haid_repository.dart';

@injectable
class GetHaidSummaryUseCase extends UseCase<HaidSummary, NoParams> {
  final HaidRepository _repository;

  const GetHaidSummaryUseCase(this._repository);

  @override
  Future<HaidSummary> processCall(NoParams params) {
    return _repository.getSummary();
  }
}

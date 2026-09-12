import 'package:injectable/injectable.dart';

import '../repositories/khatam_repository.dart';

@injectable
class WatchPlanCancelledUseCase {
  final KhatamRepository _repository;

  const WatchPlanCancelledUseCase(this._repository);

  Stream<String> call() => _repository.onPlanCancelled;
}

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

@injectable
class CheckAuthStatusUseCase implements UseCase<bool, NoParams> {
  final AuthRepository _repository;

  const CheckAuthStatusUseCase(this._repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) {
    return _repository.isAuthenticated();
  }
}

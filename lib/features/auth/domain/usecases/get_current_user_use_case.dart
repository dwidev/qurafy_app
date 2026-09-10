import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/user.dart';
import '../repositories/auth_repository.dart';

@injectable
class GetCurrentUserUseCase extends UseCase<User?, NoParams> {
  final AuthRepository _repository;

  const GetCurrentUserUseCase(this._repository);

  @override
  Future<User?> processCall(NoParams params) {
    return _repository.getCurrentUser();
  }
}

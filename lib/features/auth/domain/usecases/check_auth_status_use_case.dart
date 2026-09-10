import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

@injectable
class CheckAuthStatusUseCase extends UseCase<bool, NoParams> {
  final AuthRepository _repository;

  const CheckAuthStatusUseCase(this._repository);

  @override
  Future<bool> processCall(NoParams params) {
    return _repository.isAuthenticated();
  }
}

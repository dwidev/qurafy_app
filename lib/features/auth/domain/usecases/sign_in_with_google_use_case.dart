import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/user.dart';
import '../repositories/auth_repository.dart';

@injectable
class SignInWithGoogleUseCase extends UseCase<User, NoParams> {
  final AuthRepository _repository;

  const SignInWithGoogleUseCase(this._repository);

  @override
  Future<User> processCall(NoParams params) {
    return _repository.signInWithGoogle();
  }
}

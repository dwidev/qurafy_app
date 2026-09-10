import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user.dart';
import '../repositories/auth_repository.dart';

@injectable
class SignInWithGoogleUseCase implements UseCase<User, String> {
  final AuthRepository _repository;

  const SignInWithGoogleUseCase(this._repository);

  @override
  Future<Either<Failure, User>> call(String idToken) {
    if (idToken.trim().isEmpty) {
      return Future.value(
        const Left(ValidationFailure(message: 'Invalid Google ID token.')),
      );
    }
    return _repository.signInWithGoogle(idToken);
  }
}

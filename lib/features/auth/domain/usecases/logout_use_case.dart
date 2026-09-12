import 'package:injectable/injectable.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

@injectable
class LogoutUseCase extends UseCase<void, NoParams> {
  final AuthRepository _repository;
  final KhatamRepository _khatamRepository;
  const LogoutUseCase(this._repository, this._khatamRepository);

  @override
  Future<void> processCall(NoParams params) async {
    _khatamRepository.clearCache();
    return _repository.logout();
  }
}

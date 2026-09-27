import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_config.dart';
import '../repositories/focus_lock_repository.dart';

/// Membaca pilihan aplikasi yang tersimpan, tanpa menyentuh native.
@injectable
class GetFocusLockConfigUseCase extends UseCase<FocusLockConfig?, NoParams> {
  final FocusLockRepository _repository;

  const GetFocusLockConfigUseCase(this._repository);

  @override
  Future<FocusLockConfig?> processCall(NoParams params) {
    return _repository.loadConfig();
  }
}

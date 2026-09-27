import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_config.dart';
import '../repositories/focus_lock_repository.dart';

/// Meminta izin Screen Time lalu membuka picker aplikasi native.
///
/// Mengembalikan `null` kalau user membatalkan pemilihan, atau config lama
/// tetap berlaku.
@injectable
class PickFocusLockAppsUseCase extends UseCase<FocusLockConfig?, NoParams> {
  final FocusLockRepository _repository;

  const PickFocusLockAppsUseCase(this._repository);

  @override
  Future<FocusLockConfig?> processCall(NoParams params) {
    return _repository.pickApps();
  }
}

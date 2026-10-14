import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/focus_lock_repository.dart';

/// Melepas seluruh shield. Aman dipanggil walau tidak ada shield aktif.
@injectable
class ReleaseFocusLockUseCase extends UseCase<void, NoParams> {
  final FocusLockRepository _repository;

  const ReleaseFocusLockUseCase(this._repository);

  @override
  Future<void> processCall(NoParams params) {
    return _repository.release();
  }
}

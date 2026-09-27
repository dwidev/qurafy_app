import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_app.dart';
import '../repositories/focus_lock_repository.dart';

/// Membaca aplikasi terpasang yang bisa dikunci user.
///
/// Hanya berisi hasil di Android; di iOS repository melempar `UNSUPPORTED_OS`
/// karena sistem tidak pernah membuka daftar aplikasinya ke Dart.
@injectable
class ListFocusLockAppsUseCase extends UseCase<List<FocusLockApp>, NoParams> {
  final FocusLockRepository _repository;

  const ListFocusLockAppsUseCase(this._repository);

  @override
  Future<List<FocusLockApp>> processCall(NoParams params) {
    return _repository.listInstalledApps();
  }
}

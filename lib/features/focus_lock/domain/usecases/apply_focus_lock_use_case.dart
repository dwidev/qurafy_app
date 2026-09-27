import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/focus_lock_repository.dart';

/// Memasang shield untuk pilihan aplikasi yang tersimpan.
///
/// Mengembalikan `true` kalau shield benar-benar terpasang, `false` kalau user
/// belum pernah memilih aplikasi. Sesi baca tetap boleh lanjut saat `false`.
@injectable
class ApplyFocusLockUseCase extends UseCase<bool, NoParams> {
  final FocusLockRepository _repository;

  const ApplyFocusLockUseCase(this._repository);

  @override
  Future<bool> processCall(NoParams params) async {
    final config = await _repository.loadConfig();
    if (config == null || !config.hasSelection) return false;

    await _repository.apply(config);
    return true;
  }
}

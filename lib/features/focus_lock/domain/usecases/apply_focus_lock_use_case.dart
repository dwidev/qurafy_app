import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/focus_lock_repository.dart';

/// Memasang kunci.
///
/// Mengembalikan `true` kalau kunci benar-benar terpasang, `false` kalau
/// platformnya butuh daftar aplikasi tersimpan sementara user belum pernah
/// memilih. Sesi baca tetap boleh lanjut saat `false`.
@injectable
class ApplyFocusLockUseCase extends UseCase<bool, NoParams> {
  final FocusLockRepository _repository;

  const ApplyFocusLockUseCase(this._repository);

  @override
  Future<bool> processCall(NoParams params) async {
    // iOS: kunci tidak bisa dipasang tanpa pilihan aplikasi. Android: tidak ada
    // pilihan yang dibutuhkan, jadi langsung pasang.
    if (_repository.requiresSelection) {
      final config = await _repository.loadConfig();
      if (config == null || !config.hasSelection) return false;
    }

    await _repository.apply();
    return true;
  }
}

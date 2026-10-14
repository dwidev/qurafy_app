import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_config.dart';
import '../repositories/focus_lock_repository.dart';

/// Membuka pemilihan aplikasi milik sistem dan menyimpan hasilnya.
///
/// Hanya iOS: `FamilyActivityPicker` tidak punya padanan di Android, dan
/// repository melempar `PICKER_UNAVAILABLE` di sana. Mengembalikan `null` kalau
/// user menutup picker tanpa memilih — pilihan lama yang dipakai.
@injectable
class PickFocusLockAppsUseCase extends UseCase<FocusLockConfig?, NoParams> {
  final FocusLockRepository _repository;

  const PickFocusLockAppsUseCase(this._repository);

  @override
  Future<FocusLockConfig?> processCall(NoParams params) {
    return _repository.pickApps();
  }
}

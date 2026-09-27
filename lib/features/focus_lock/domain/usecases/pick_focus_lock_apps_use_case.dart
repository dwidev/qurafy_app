import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_pick_outcome.dart';
import '../repositories/focus_lock_repository.dart';

/// Meminta izin lalu membuka pemilihan aplikasi.
///
/// Hasilnya menandai ke mana pemilihan berlanjut: iOS membukanya lewat picker
/// native dan mengembalikan config baru, Android meminta UI Qurafy membuka
/// layar pemilihan sendiri.
@injectable
class PickFocusLockAppsUseCase extends UseCase<FocusLockPickOutcome, NoParams> {
  final FocusLockRepository _repository;

  const PickFocusLockAppsUseCase(this._repository);

  @override
  Future<FocusLockPickOutcome> processCall(NoParams params) {
    return _repository.pickApps();
  }
}

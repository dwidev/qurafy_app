import 'package:injectable/injectable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_config.dart';
import '../repositories/focus_lock_repository.dart';

/// Parameter rekonsiliasi.
///
/// [hasActiveSession] dikirim pemanggil, bukan dibaca sendiri: fitur
/// `focus_lock` tidak boleh mengimpor state fitur `read`.
class ReconcileFocusLockParams {
  final bool hasActiveSession;

  const ReconcileFocusLockParams({required this.hasActiveSession});
}

/// Menyamakan state shield dengan state sesi baca saat aplikasi dibuka kembali.
///
/// Shield hidup di sistem operasi dan bertahan melewati force-quit maupun
/// reboot, jadi statusnya bisa berbeda dari yang diharapkan aplikasi. Aksi
/// yang diambil bersifat mengamankan: shield yatim dilepas, bukan dibiarkan
/// mengunci aplikasi lain tanpa sesi.
@injectable
class ReconcileFocusLockUseCase
    extends UseCase<FocusLockReconcileAction, ReconcileFocusLockParams> {
  final FocusLockRepository _repository;

  const ReconcileFocusLockUseCase(this._repository);

  @override
  Future<FocusLockReconcileAction> processCall(
    ReconcileFocusLockParams params,
  ) async {
    final status = await _repository.status();

    if (status.authStatus == FocusLockAuthStatus.unsupported) {
      return FocusLockReconcileAction.unsupported;
    }

    if (!params.hasActiveSession) {
      if (!status.isShieldActive) return FocusLockReconcileAction.none;

      await _repository.release();
      return FocusLockReconcileAction.released;
    }

    if (!status.isSelectionValid) {
      return FocusLockReconcileAction.selectionInvalid;
    }

    return FocusLockReconcileAction.none;
  }
}

import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_config.dart';
import '../repositories/focus_lock_repository.dart';

/// Membaca state kunci langsung dari platform: izin, shield aktif, dan apakah
/// penjaganya benar-benar berjalan.
///
/// Dipakai setiap kali layar dibuka atau aplikasi kembali ke depan. Izin
/// Android hanya bisa diubah user di Pengaturan sistem, jadi satu-satunya cara
/// tahu jawabannya adalah bertanya ulang ke platform — config di storage tidak
/// pernah memuatnya.
///
/// Berbeda dengan `ReconcileFocusLockUseCase`: usecase ini tidak mengubah apa
/// pun, jadi aman dipanggil di tengah sesi baca.
@injectable
class GetFocusLockStatusUseCase extends UseCase<FocusLockStatus, NoParams> {
  final FocusLockRepository _repository;

  const GetFocusLockStatusUseCase(this._repository);

  @override
  Future<FocusLockStatus> processCall(NoParams params) {
    return _repository.status();
  }
}

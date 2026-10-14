import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/focus_lock_repository.dart';

/// Membaca ulang status izin dari platform.
///
/// Dipakai layar pemilihan Android: user bisa memberi atau mencabut izin di
/// Pengaturan, lalu kembali ke Qurafy. Status yang dipakai harus yang terbaru,
/// bukan yang tersimpan saat layar dibuka.
@injectable
class RequestFocusLockAuthUseCase extends UseCase<String, NoParams> {
  final FocusLockRepository _repository;

  const RequestFocusLockAuthUseCase(this._repository);

  @override
  Future<String> processCall(NoParams params) {
    return _repository.requestAuthorization();
  }
}

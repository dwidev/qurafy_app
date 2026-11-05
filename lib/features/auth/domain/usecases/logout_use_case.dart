import 'package:injectable/injectable.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../subscription/domain/repositories/subscription_repository.dart';
import '../repositories/auth_repository.dart';

/// Membersihkan sesi beserta data turunannya.
///
/// Cache entitlement dihapus selagi profil pengguna masih tersimpan —
/// `AuthRepository.logout()` mengosongkannya, dan setelah itu `userId` pemilik
/// cache tidak lagi bisa diketahui. Akun berikutnya di perangkat ini tidak
/// boleh mewarisi tier Pro milik akun yang keluar.
@injectable
class LogoutUseCase extends UseCase<void, NoParams> {
  final AuthRepository _repository;
  final KhatamRepository _khatamRepository;
  final SubscriptionRepository _subscriptionRepository;

  const LogoutUseCase(
    this._repository,
    this._khatamRepository,
    this._subscriptionRepository,
  );

  @override
  Future<void> processCall(NoParams params) async {
    _khatamRepository.clearCache();

    final user = await _repository.getCurrentUser();
    if (user != null) {
      await _subscriptionRepository.clearCachedEntitlements(user.id);
    }

    return _repository.logout();
  }
}

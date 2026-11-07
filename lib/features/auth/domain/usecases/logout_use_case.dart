import 'package:injectable/injectable.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../khatam/domain/services/khatam_widget_data_service.dart';
import '../../../subscription/domain/repositories/subscription_repository.dart';
import '../repositories/auth_repository.dart';

/// Membersihkan sesi beserta data turunannya.
///
/// Cache entitlement dihapus selagi profil pengguna masih tersimpan —
/// `AuthRepository.logout()` mengosongkannya, dan setelah itu `userId` pemilik
/// cache tidak lagi bisa diketahui. Akun berikutnya di perangkat ini tidak
/// boleh mewarisi tier Pro milik akun yang keluar. Widget khatam ikut
/// dikosongkan agar kembali ke empty state.
@injectable
class LogoutUseCase extends UseCase<void, NoParams> {
  final AuthRepository _repository;
  final KhatamRepository _khatamRepository;
  final SubscriptionRepository _subscriptionRepository;
  final KhatamWidgetDataService _khatamWidgetData;

  const LogoutUseCase(
    this._repository,
    this._khatamRepository,
    this._subscriptionRepository,
    this._khatamWidgetData,
  );

  @override
  Future<void> processCall(NoParams params) async {
    _khatamRepository.clearCache();
    await _khatamWidgetData.clear();

    final user = await _repository.getCurrentUser();
    if (user != null) {
      await _subscriptionRepository.clearCachedEntitlements(user.id);
    }

    return _repository.logout();
  }
}

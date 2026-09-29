import 'package:injectable/injectable.dart';

import '../../../../core/services/push_notification_service.dart';
import '../../../reminders/domain/repositories/reminder_repository.dart';
import '../../domain/entities/auth_token.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../datasources/firebase_auth_remote_data_source.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuthRemoteDataSource _firebaseAuthRemoteDataSource;
  final AuthRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _localDataSource;
  final ReminderRepository _reminderRepository;
  final PushNotificationService _pushNotificationService;

  const AuthRepositoryImpl(
    this._firebaseAuthRemoteDataSource,
    this._remoteDataSource,
    this._localDataSource,
    this._reminderRepository,
    this._pushNotificationService,
  );

  @override
  Future<User> signInWithGoogle() async {
    final idToken = await _firebaseAuthRemoteDataSource.getFirebaseIdToken();
    final result = await _remoteDataSource.signInWithGoogle(idToken);
    await _localDataSource.saveAuthData(token: result.token, user: result.user);
    return result.user;
  }

  @override
  Future<AuthToken> refreshToken(String refreshToken) async {
    final token = await _remoteDataSource.refreshToken(refreshToken);
    final currentUser = await _localDataSource.getCachedUser();
    if (currentUser != null) {
      await _localDataSource.saveAuthData(token: token, user: currentUser);
    }
    return token;
  }

  @override
  Future<void> logout() async {
    // Token perangkat dicabut selagi sesi masih sah. Tanpa langkah ini
    // perangkat terus menerima pengingat pengguna sebelumnya, dan
    // kegagalannya senyap — server menjawab `200` untuk token yang tidak
    // dikenal, jadi tidak ada error yang bisa ditangkap sebagai penanda.
    await _unregisterCurrentDevice();

    final refreshToken = await _localDataSource.getRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await _remoteDataSource.logout(refreshToken);
      } catch (_) {}
    }

    _reminderRepository.clearCache();

    await Future.wait([
      _firebaseAuthRemoteDataSource.signOut(),
      _localDataSource.clearAuthData(),
    ]);
  }

  Future<void> _unregisterCurrentDevice() async {
    try {
      final token = await _pushNotificationService.getToken();
      if (token == null || token.isEmpty) return;
      await _reminderRepository.unregisterDevice(token: token);
    } catch (_) {
      // Keluar dari akun tidak boleh gagal hanya karena pencabutan token.
    }
  }

  @override
  Future<User?> getCurrentUser() {
    return _localDataSource.getCachedUser();
  }

  @override
  Future<bool> isAuthenticated() async {
    final token = await _localDataSource.getAccessToken();
    return token != null && token.isNotEmpty;
  }
}

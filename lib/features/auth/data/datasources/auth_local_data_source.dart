import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/network/error/exceptions.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../models/auth_token_model.dart';
import '../models/user_model.dart';

abstract class AuthLocalDataSource {
  Future<void> saveAuthData({
    required AuthTokenModel token,
    required UserModel user,
  });
  Future<UserModel?> getCachedUser();
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> clearAuthData();
}

@LazySingleton(as: AuthLocalDataSource)
class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SecureStorageService _secureStorage;
  final SharedPreferences _prefs;

  const AuthLocalDataSourceImpl(this._secureStorage, this._prefs);

  @override
  Future<void> saveAuthData({
    required AuthTokenModel token,
    required UserModel user,
  }) async {
    try {
      await _secureStorage.saveTokens(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
        expiresIn: token.expiresIn,
      );
      await _prefs.setString(
        StorageKeys.userProfile,
        jsonEncode(user.toJson()),
      );
    } catch (_) {
      throw const CacheException(code: 'CACHE_ERROR');
    }
  }

  @override
  Future<UserModel?> getCachedUser() async {
    try {
      final raw = _prefs.getString(StorageKeys.userProfile);
      if (raw == null || raw.isEmpty) return null;
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getAccessToken() => _secureStorage.getAccessToken();

  @override
  Future<String?> getRefreshToken() => _secureStorage.getRefreshToken();

  @override
  Future<void> clearAuthData() async {
    try {
      await _secureStorage.clearTokens();
      // Draft sesi baca, hitungan zikir, dan riwayat putar bersifat
      // perangkat; jangan sampai akun berikutnya mewarisi sisa sesi akun lama.
      await Future.wait([
        _prefs.remove(StorageKeys.userProfile),
        _prefs.remove(StorageKeys.focusSession),
        _prefs.remove(StorageKeys.zikirSession),
        _prefs.remove(StorageKeys.playbackHistory),
      ]);
    } catch (_) {
      throw const CacheException(code: 'CACHE_ERROR');
    }
  }
}

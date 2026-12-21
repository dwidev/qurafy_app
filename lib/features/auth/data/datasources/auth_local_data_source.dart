import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/crashlytics_reporter.dart';
import '../../../../core/errors/error_sanitizer.dart';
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
    // Simpan token dulu; bila secure storage gagal, jangan sentuh profil.
    await _saveTokensWithRecovery(token);

    final profileJson = jsonEncode(user.toJson());
    try {
      final saved = await _prefs.setString(
        StorageKeys.userProfile,
        profileJson,
      );
      if (!saved) {
        throw StateError('SharedPreferences.setString mengembalikan false');
      }
    } catch (error, stack) {
      _report('preferences.write', error, stack);
      final rolledBack = await _rollbackTokensAfterProfileFailure();
      throw CacheException(
        message:
            'Gagal menyimpan profil pengguna (preferences): '
            '${_describeError(error)}'
            '${rolledBack ? '' : '; token gagal di-rollback'}',
        code: 'CACHE_ERROR',
      );
    }
  }

  /// Tulis token dengan satu percobaan pemulihan: hapus hanya key token auth
  /// (bukan key lain seperti master key refleksi) lalu tulis ulang sekali.
  Future<void> _saveTokensWithRecovery(AuthTokenModel token) async {
    try {
      await _writeTokens(token);
      return;
    } catch (error, stack) {
      _report('secure_storage.write', error, stack);
    }

    try {
      await _secureStorage.clearTokens();
    } catch (error, stack) {
      // Key rusak bisa membuat delete ikut gagal; tulis ulang tetap dicoba.
      _report('secure_storage.recovery_clear', error, stack);
    }

    try {
      await _writeTokens(token);
    } catch (error, stack) {
      _report('secure_storage.retry', error, stack);
      throw CacheException(
        message:
            'Gagal menyimpan token sesi (secure_storage): '
            '${_describeError(error)}',
        code: 'CACHE_ERROR',
      );
    }
  }

  Future<void> _writeTokens(AuthTokenModel token) {
    return _secureStorage.saveTokens(
      accessToken: token.accessToken,
      refreshToken: token.refreshToken,
      expiresIn: token.expiresIn,
    );
  }

  Future<bool> _rollbackTokensAfterProfileFailure() async {
    try {
      await _secureStorage.clearTokens();
      return true;
    } catch (error, stack) {
      _report('secure_storage.rollback', error, stack);
      return false;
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
    final failures = <String>[];

    try {
      await _secureStorage.clearTokens();
    } catch (error, stack) {
      _report('clear.secure_storage', error, stack);
      failures.add('secure_storage: ${_describeError(error)}');
    }

    Future<void> removePref(String key, String label) async {
      try {
        final removed = await _prefs.remove(key);
        if (!removed) {
          failures.add('$label: preferences remove mengembalikan false');
        }
      } catch (error, stack) {
        _report('clear.$label', error, stack);
        failures.add('$label: ${_describeError(error)}');
      }
    }

    // Tetap bersihkan semua key meski salah satu operasi gagal; draft sesi
    // baca, hitungan zikir, dan riwayat putar bersifat perangkat sehingga
    // akun berikutnya tidak boleh mewarisinya.
    await Future.wait([
      removePref(StorageKeys.userProfile, 'userProfile'),
      removePref(StorageKeys.focusSession, 'focusSession'),
      removePref(StorageKeys.zikirSession, 'zikirSession'),
      removePref(StorageKeys.playbackHistory, 'playbackHistory'),
    ]);

    if (failures.isNotEmpty) {
      throw CacheException(
        message: 'Gagal membersihkan data sesi: ${failures.join('; ')}',
        code: 'CACHE_ERROR',
      );
    }
  }

  void _report(String stage, Object error, StackTrace stack) {
    final description = _describeError(error);
    if (kDebugMode) {
      debugPrint('[AuthLocalDataSource] $stage gagal: $description');
      debugPrintStack(stackTrace: stack);
    }
    unawaited(CrashlyticsReporter.reportException(error, stack));
  }

  String _describeError(Object error) {
    final raw = sanitizeForCrashlytics(error.toString());
    final trimmed = raw.length > 160 ? '${raw.substring(0, 160)}…' : raw;
    return '${error.runtimeType}: $trimmed';
  }
}

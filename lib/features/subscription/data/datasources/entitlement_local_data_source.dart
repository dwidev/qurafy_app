import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/network/error/exceptions.dart';
import '../models/cached_entitlements.dart';
import '../models/entitlements_model.dart';

/// Cache snapshot entitlement per pengguna di `SharedPreferences`.
///
/// Kenapa `SharedPreferences` dan bukan secure storage: isi cache tidak
/// membawa token apa pun, hanya tier & daftar fitur. Nilainya pun tidak
/// memperluas hak — server tetap menolak permintaan Pro dari akun Free
/// (`422 *_PRO_REQUIRED`), jadi cache hanya memangkas kedipan Free→Pro saat
/// aplikasi dibuka.
abstract class EntitlementLocalDataSource {
  Future<CachedEntitlements?> getCached(String userId);

  Future<void> save(String userId, EntitlementsModel entitlements);

  Future<void> clear(String userId);

  /// Semua `userId` yang masih punya cache di perangkat ini.
  ///
  /// Dipakai untuk membuang sisa akun lain saat login. Tidak disimpan sebagai
  /// indeks terpisah supaya tidak ada dua sumber yang bisa tidak sinkron.
  Future<List<String>> cachedUserIds();
}

@LazySingleton(as: EntitlementLocalDataSource)
class EntitlementLocalDataSourceImpl implements EntitlementLocalDataSource {
  final SharedPreferences _prefs;

  const EntitlementLocalDataSourceImpl(this._prefs);

  /// Cache milik [userId], atau `null` bila belum ada, kosong, atau rusak.
  ///
  /// Kegagalan baca dan format lama dibaca sebagai "tidak ada cache": cache
  /// hanya memangkas kedipan tampilan, jadi tidak boleh menghalangi pemuatan
  /// dari server.
  @override
  Future<CachedEntitlements?> getCached(String userId) async {
    if (userId.isEmpty) return null;
    try {
      final raw = _prefs.getString(StorageKeys.entitlementsCache(userId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return CachedEntitlements.tryFromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan snapshot [entitlements] milik [userId].
  ///
  /// Waktu tulis disimpan dalam UTC supaya perbandingan dengan `expiresAt`
  /// dari server tidak bergantung pada zona waktu perangkat. Kegagalan
  /// penyimpanan dilaporkan sebagai [CacheException].
  @override
  Future<void> save(String userId, EntitlementsModel entitlements) async {
    if (userId.isEmpty) return;
    try {
      final cached = CachedEntitlements(
        entitlements: entitlements,
        cachedAt: DateTime.now().toUtc(),
      );
      await _prefs.setString(
        StorageKeys.entitlementsCache(userId),
        jsonEncode(cached.toJson()),
      );
    } catch (e) {
      throw CacheException(message: 'Failed to cache entitlements: $e');
    }
  }

  @override
  Future<void> clear(String userId) async {
    if (userId.isEmpty) return;
    try {
      await _prefs.remove(StorageKeys.entitlementsCache(userId));
    } catch (e) {
      throw CacheException(message: 'Failed to clear cached entitlements: $e');
    }
  }

  @override
  Future<List<String>> cachedUserIds() async {
    const prefix = StorageKeys.entitlementsCachePrefix;
    return _prefs
        .getKeys()
        .where((key) => key.startsWith(prefix))
        .map((key) => key.substring(prefix.length))
        .where((userId) => userId.isNotEmpty)
        .toList();
  }
}

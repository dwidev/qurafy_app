import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Cache in-memory bersama untuk response/nilai yang read-only selama app
/// berjalan.
///
/// Subclass hanya dipakai bila satu domain butuh perilaku khusus, mis.
/// `QuranCacheManager` yang memakai TTL default satu jam. Selain itu cukup
/// inject class ini dan tentukan TTL per entry lewat [put] atau [getOrLoad].
///
/// Key wajib ber-prefix domain (`quran:`, `calendar:`, `prayer:`, …) supaya
/// invalidasi per domain bisa memakai [clearPrefix] dan tidak menghapus cache
/// domain lain.
///
/// Bukan cache persisten: isi hilang saat proses app berakhir.
@lazySingleton
class QurafyInMemoryCacheManager {
  final Map<String, _CacheEntry> _entries = {};
  final Map<String, Future<Object?>> _inFlight = {};

  /// Naik setiap [clear]. Load yang mulai sebelum clear tidak boleh menulis
  /// hasilnya sesudahnya: data milik sesi lama tidak boleh masuk kembali ke
  /// cache yang baru dikosongkan (mis. setelah logout lalu ganti akun).
  int _generation = 0;

  /// TTL untuk entry tanpa `ttl` eksplisit. `null` berarti tidak pernah basi
  /// selama app berjalan.
  @protected
  Duration? get defaultTtl => null;

  /// Nilai untuk [key], atau `null` bila kosong atau sudah lewat TTL.
  ///
  /// Entry basi dibuang saat dibaca supaya tidak menumpuk. [now] hanya dipakai
  /// test untuk mensimulasikan waktu.
  T? get<T>(String key, {DateTime? now}) {
    final entry = _entries[key];
    if (entry == null) return null;

    final expiresAt = entry.expiresAt;
    if (expiresAt != null && !(now ?? DateTime.now()).isBefore(expiresAt)) {
      _entries.remove(key);
      return null;
    }
    return entry.value as T;
  }

  /// Simpan [value] untuk [key], menggantikan entry lama bila ada.
  ///
  /// [ttl] kosong memakai [defaultTtl].
  void put<T>(String key, T value, {Duration? ttl, DateTime? now}) {
    final effectiveTtl = ttl ?? defaultTtl;
    final at = now ?? DateTime.now();
    _entries[key] = _CacheEntry(
      value,
      effectiveTtl == null ? null : at.add(effectiveTtl),
    );
  }

  /// Nilai cache untuk [key], atau jalankan [load] sekali lalu simpan.
  ///
  /// Pemanggil yang datang bersamaan menunggu future yang sama, jadi [load]
  /// tidak pernah berjalan dobel untuk key yang sama. [ignoreCache] melewati
  /// pengecekan cache tapi tetap ikut single-flight — dipakai pemanggil yang
  /// harus selalu menghitung ulang (mis. jadwal sholat mengikuti posisi).
  Future<T> getOrLoad<T>(
    String key,
    Future<T> Function() load, {
    Duration? ttl,
    DateTime? now,
    bool ignoreCache = false,
  }) async {
    if (!ignoreCache) {
      final hit = get<T>(key, now: now);
      if (hit != null) return hit;
    }

    final inFlight = _inFlight[key];
    if (inFlight != null) return await inFlight as T;

    final generation = _generation;
    final future = load();
    _inFlight[key] = future;
    try {
      final value = await future;
      if (generation == _generation) {
        put<T>(key, value, ttl: ttl, now: now);
      }
      return value;
    } finally {
      _inFlight.remove(key);
    }
  }

  void remove(String key) {
    _entries.remove(key);
    _inFlight.remove(key);
  }

  /// Buang semua entry yang key-nya diawali [prefix].
  void clearPrefix(String prefix) {
    _entries.removeWhere((key, _) => key.startsWith(prefix));
    _inFlight.removeWhere((key, _) => key.startsWith(prefix));
  }

  void clear() {
    _generation++;
    _entries.clear();
    _inFlight.clear();
  }
}

class _CacheEntry {
  final Object? value;

  /// `null` berarti entry tidak pernah basi selama app berjalan.
  final DateTime? expiresAt;

  const _CacheEntry(this.value, this.expiresAt);
}

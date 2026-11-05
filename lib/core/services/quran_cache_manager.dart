import 'package:injectable/injectable.dart';

/// Cache in-memory response API Quran selama [ttl] per entry.
///
/// Key dibangun pemanggil dari parameter request (lihat
/// `docs/quran-cache-manager.md`). Cache hidup selama proses app berjalan dan
/// kosong sendiri saat app di-kill, jadi tidak perlu penyimpanan persisten.
@lazySingleton
class QuranCacheManager {
  /// Umur maksimal satu entry sebelum dianggap basi.
  static const Duration ttl = Duration(hours: 1);

  final Map<String, _CacheEntry> _entries = {};

  /// Nilai untuk [key], atau `null` bila tidak ada atau sudah lewat [ttl].
  ///
  /// Entry basi langsung dibuang supaya tidak menumpuk. [now] hanya dipakai
  /// test untuk mensimulasikan waktu tanpa menunggu satu jam.
  T? get<T>(String key, {DateTime? now}) {
    final entry = _entries[key];
    if (entry == null) return null;

    final at = now ?? DateTime.now();
    if (at.difference(entry.cachedAt) >= ttl) {
      _entries.remove(key);
      return null;
    }
    return entry.value as T;
  }

  /// Simpan [value] untuk [key], menggantikan entry lama bila ada.
  void put<T>(String key, T value) {
    _entries[key] = _CacheEntry(value, DateTime.now());
  }

  /// Buang seluruh isi cache.
  void clear() => _entries.clear();
}

class _CacheEntry {
  final Object? value;
  final DateTime cachedAt;

  const _CacheEntry(this.value, this.cachedAt);
}

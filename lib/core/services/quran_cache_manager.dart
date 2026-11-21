import 'package:injectable/injectable.dart';

import '../../core/storage/qurafy_in_memory_cache_manager.dart';

/// Cache in-memory response API Quran selama [ttl] per entry.
///
/// Hanya TTL default yang berbeda dari [QurafyInMemoryCacheManager]; seluruh
/// perilaku get/put/clear diwarisi. Key dibangun pemanggil dari parameter
/// request (lihat `docs/quran-cache-manager.md`). Cache hidup selama proses app
/// berjalan dan kosong sendiri saat app di-kill, jadi tidak perlu penyimpanan
/// persisten.
@lazySingleton
class QuranCacheManager extends QurafyInMemoryCacheManager {
  /// Umur maksimal satu entry sebelum dianggap basi.
  static const Duration ttl = Duration(hours: 1);

  @override
  Duration? get defaultTtl => ttl;
}

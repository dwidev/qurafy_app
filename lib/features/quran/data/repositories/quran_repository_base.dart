import '../../../../core/services/quran_cache_manager.dart';
import '../../domain/entities/mushaf_page.dart';
import '../../domain/repositories/quran_repository.dart';
import '../datasources/quran_remote_data_source.dart';

/// Basis repository Quran yang memusatkan akses cache in-memory.
///
/// Setiap method read-only membungkus fetch remote lewat [cached] supaya
/// response yang sama tidak dipanggil ulang selama masih segar. Domain tetap
/// tidak tahu-menahu soal cache.
abstract class QuranRepositoryBase implements QuranRepository {
  final QuranRemoteDataSource remoteDataSource;
  final QuranCacheManager cache;

  const QuranRepositoryBase(this.remoteDataSource, this.cache);

  /// Nilai cache untuk [key] bila masih segar; jika tidak, jalankan [fetch]
  /// lalu simpan hasilnya.
  Future<T> cached<T>(String key, Future<T> Function() fetch) async {
    final hit = cache.get<T>(key);
    if (hit != null) return hit;

    final value = await fetch();
    cache.put(key, value);
    return value;
  }

  /// Normalisasi recitation ke default backend (`7`) supaya key tetap stabil
  /// untuk response yang sama.
  int recitationKey(int? recitationId) => recitationId ?? 7;

  /// Key cache halaman mushaf; dipakai jalur baca dan peek agar konsisten.
  String mushafPageKey(int page, {int? recitationId}) =>
      'quran:mushaf:page:$page:recitation:${recitationKey(recitationId)}';

  @override
  MushafPage? peekMushafPage(int page, {int? recitationId}) {
    return cache.get<MushafPage>(
      mushafPageKey(page, recitationId: recitationId),
    );
  }
}

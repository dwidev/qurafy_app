import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';
import '../../domain/entities/inspiration_category.dart';
import '../../domain/repositories/inspiration_repository.dart';
import '../datasources/inspiration_remote_data_source.dart';

/// Cache in-memory bersama; kunci selalu memuat bahasa karena isi katalog
/// berbeda per bahasa.
@LazySingleton(as: InspirationRepository)
class InspirationRepositoryImpl implements InspirationRepository {
  static const Duration _ttl = Duration(hours: 1);

  final InspirationRemoteDataSource _remote;
  final QurafyInMemoryCacheManager _cache;

  const InspirationRepositoryImpl(this._remote, this._cache);

  @override
  Future<List<InspirationCategory>> getCategories({required String lang}) {
    return _cache.getOrLoad<List<InspirationCategory>>(
      'inspiration:categories:$lang',
      () => _remote.getCategories(lang: lang),
      ttl: _ttl,
    );
  }

  @override
  Future<InspirationCategoryDetail> getCategory({
    required String slug,
    required String lang,
  }) {
    return _cache.getOrLoad<InspirationCategoryDetail>(
      'inspiration:category:$slug:$lang',
      () => _remote.getCategory(slug: slug, lang: lang),
      ttl: _ttl,
    );
  }
}

import 'package:injectable/injectable.dart';

import '../../domain/repositories/gold_price_repository.dart';
import '../datasources/gold_price_local_data_source.dart';
import '../datasources/gold_price_remote_data_source.dart';

@LazySingleton(as: GoldPriceRepository)
class GoldPriceRepositoryImpl implements GoldPriceRepository {
  static const Duration _cacheTtl = Duration(hours: 6);

  final GoldPriceRemoteDataSource _remoteDataSource;
  final GoldPriceLocalDataSource _localDataSource;

  const GoldPriceRepositoryImpl(this._remoteDataSource, this._localDataSource);

  @override
  Future<double> getIdrPerOunce({bool forceRefresh = false}) async {
    final cached = _localDataSource.readIdrPerOunce();
    final savedAt = _localDataSource.readSavedAt();
    final isFresh =
        cached != null &&
        savedAt != null &&
        DateTime.now().difference(savedAt) < _cacheTtl;
    if (!forceRefresh && isFresh) return cached;

    try {
      final fresh = await _remoteDataSource.getIdrPerOunce();
      await _localDataSource.save(fresh, DateTime.now());
      return fresh;
    } catch (_) {
      if (!forceRefresh && cached != null) return cached;
      rethrow;
    }
  }
}

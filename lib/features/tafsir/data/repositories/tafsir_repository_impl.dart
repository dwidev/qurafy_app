import 'package:injectable/injectable.dart';

import '../../domain/entities/tafsir.dart';
import '../../domain/repositories/tafsir_repository.dart';
import '../datasources/tafsir_remote_data_source.dart';

@LazySingleton(as: TafsirRepository)
class TafsirRepositoryImpl implements TafsirRepository {
  final TafsirRemoteDataSource _remoteDataSource;

  const TafsirRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<Tafsir>> getTafsir(String verseKey) {
    return _remoteDataSource.getTafsir(verseKey);
  }
}

import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/tafsir_model.dart';

abstract class TafsirRemoteDataSource {
  /// Seluruh sumber tafsir yang tersedia untuk satu ayat.
  ///
  /// Sumber yang tidak punya tafsir untuk ayat itu tidak disertakan server,
  /// jadi hasil bisa berisi 0–4 entri.
  Future<List<TafsirModel>> getTafsir(String verseKey, {String? source});
}

@LazySingleton(as: TafsirRemoteDataSource)
class TafsirRemoteDataSourceImpl implements TafsirRemoteDataSource {
  final DioClient _client;

  const TafsirRemoteDataSourceImpl(this._client);

  @override
  Future<List<TafsirModel>> getTafsir(String verseKey, {String? source}) async {
    final response = await _client.get(
      ApiEndpoints.quranTafsir(verseKey),
      queryParameters: {'source': ?source},
    );

    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'] as List<dynamic>;

    return data
        .map((e) => TafsirModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

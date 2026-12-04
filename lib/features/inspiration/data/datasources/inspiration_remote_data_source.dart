import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/inspiration_category.dart';
import '../models/inspiration_models.dart';

abstract class InspirationRemoteDataSource {
  Future<List<InspirationCategory>> getCategories({required String lang});

  Future<InspirationCategoryDetail> getCategory({
    required String slug,
    required String lang,
  });
}

@LazySingleton(as: InspirationRemoteDataSource)
class InspirationRemoteDataSourceImpl implements InspirationRemoteDataSource {
  final DioClient _client;

  const InspirationRemoteDataSourceImpl(this._client);

  @override
  Future<List<InspirationCategory>> getCategories({
    required String lang,
  }) async {
    final response = await _client.get(
      ApiEndpoints.inspirationCategories,
      queryParameters: {'lang': lang},
    );
    final raw = response.data as Map<String, dynamic>;
    final data = raw['data'];
    if (data is! List) return const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(InspirationCategoryModel.fromJson)
        .toList();
  }

  @override
  Future<InspirationCategoryDetail> getCategory({
    required String slug,
    required String lang,
  }) async {
    final response = await _client.get(
      ApiEndpoints.inspirationCategory(slug),
      queryParameters: {'lang': lang},
    );
    final raw = response.data as Map<String, dynamic>;
    return InspirationCategoryDetailModel.fromJson(
      raw['data'] as Map<String, dynamic>,
    );
  }
}

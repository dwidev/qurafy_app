import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/requests/create_bookmark_request_model.dart';
import '../models/requests/toggle_favorite_request_model.dart';
import '../models/requests/update_bookmark_note_request_model.dart';
import '../models/saved_verse_model.dart';
import '../models/saved_verses_pagination_model.dart';

abstract class SavedVersesRemoteDataSource {
  Future<SavedVersesPaginationModel> getSavedVerses({
    String? type,
    int page = 1,
    int limit = 20,
  });

  Future<ToggleFavoriteResultModel> toggleFavorite(
    ToggleFavoriteRequestModel request,
  );

  Future<SavedVerseModel> createBookmark(CreateBookmarkRequestModel request);

  Future<SavedVerseModel> updateBookmarkNote(
    String id,
    UpdateBookmarkNoteRequestModel request,
  );

  Future<void> deleteSavedVerse(String id);

  Future<void> deleteSavedVerseByVerse({
    required int surahNumber,
    required int verseNumber,
    String? type,
  });

  Future<SurahSavedStatusModel> getSurahSavedStatus(int surahNumber);
}

@LazySingleton(as: SavedVersesRemoteDataSource)
class SavedVersesRemoteDataSourceImpl implements SavedVersesRemoteDataSource {
  final DioClient _dioClient;

  SavedVersesRemoteDataSourceImpl(this._dioClient);

  @override
  Future<SavedVersesPaginationModel> getSavedVerses({
    String? type,
    int page = 1,
    int limit = 20,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};
    if (type != null) {
      queryParams['type'] = type;
    }

    final response = await _dioClient.get(
      ApiEndpoints.savedVerses,
      queryParameters: queryParams,
    );

    return SavedVersesPaginationModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<ToggleFavoriteResultModel> toggleFavorite(
    ToggleFavoriteRequestModel request,
  ) async {
    final response = await _dioClient.post(
      ApiEndpoints.savedVersesFavorite,
      data: request.toJson(),
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return ToggleFavoriteResultModel.fromJson(data);
  }

  @override
  Future<SavedVerseModel> createBookmark(
    CreateBookmarkRequestModel request,
  ) async {
    final response = await _dioClient.post(
      ApiEndpoints.savedVersesBookmark,
      data: request.toJson(),
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return SavedVerseModel.fromJson(data);
  }

  @override
  Future<SavedVerseModel> updateBookmarkNote(
    String id,
    UpdateBookmarkNoteRequestModel request,
  ) async {
    final response = await _dioClient.patch(
      ApiEndpoints.savedVersesBookmarkDetail(id),
      data: request.toJson(),
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return SavedVerseModel.fromJson(data);
  }

  @override
  Future<void> deleteSavedVerse(String id) async {
    await _dioClient.delete(ApiEndpoints.savedVerseDetail(id));
  }

  @override
  Future<void> deleteSavedVerseByVerse({
    required int surahNumber,
    required int verseNumber,
    String? type,
  }) async {
    final queryParams = <String, dynamic>{
      'surahNumber': surahNumber,
      'verseNumber': verseNumber,
    };
    if (type != null && type.isNotEmpty) {
      queryParams['type'] = type;
    }

    await _dioClient.delete(
      ApiEndpoints.savedVerses,
      queryParameters: queryParams,
    );
  }

  @override
  Future<SurahSavedStatusModel> getSurahSavedStatus(int surahNumber) async {
    final response = await _dioClient.get(
      ApiEndpoints.savedVersesStatus,
      queryParameters: {'surahNumber': surahNumber},
    );

    final data = response.data['data'] as Map<String, dynamic>;
    return SurahSavedStatusModel.fromJson(data);
  }
}

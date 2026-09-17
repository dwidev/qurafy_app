import 'package:injectable/injectable.dart';

import '../../domain/entities/saved_verse.dart';
import '../../domain/entities/saved_verses_pagination.dart';
import '../../domain/repositories/saved_verses_repository.dart';
import '../datasources/saved_verses_remote_data_source.dart';
import '../models/requests/create_bookmark_request_model.dart';
import '../models/requests/toggle_favorite_request_model.dart';
import '../models/requests/update_bookmark_note_request_model.dart';

@LazySingleton(as: SavedVersesRepository)
class SavedVersesRepositoryImpl implements SavedVersesRepository {
  final SavedVersesRemoteDataSource _remoteDataSource;

  SavedVersesRepositoryImpl(this._remoteDataSource);

  @override
  Future<SavedVersesPagination> getSavedVerses({
    SavedVerseType? type,
    int page = 1,
    int limit = 20,
  }) async {
    final typeStr = type == SavedVerseType.favorite
        ? 'favorite'
        : type == SavedVerseType.bookmark
        ? 'bookmark'
        : null;

    return _remoteDataSource.getSavedVerses(
      type: typeStr,
      page: page,
      limit: limit,
    );
  }

  @override
  Future<ToggleFavoriteResult> addFavorite({
    required int surahNumber,
    required int verseNumber,
  }) async {
    return _remoteDataSource.toggleFavorite(
      ToggleFavoriteRequestModel(
        surahNumber: surahNumber,
        verseNumber: verseNumber,
      ),
    );
  }

  @override
  Future<SavedVerse> createBookmark({
    required int surahNumber,
    required int verseNumber,
    required String note,
  }) async {
    return _remoteDataSource.createBookmark(
      CreateBookmarkRequestModel(
        surahNumber: surahNumber,
        verseNumber: verseNumber,
        note: note,
      ),
    );
  }

  @override
  Future<SavedVerse> updateBookmarkNote({
    required String id,
    required String note,
  }) async {
    return _remoteDataSource.updateBookmarkNote(
      id,
      UpdateBookmarkNoteRequestModel(note: note),
    );
  }

  @override
  Future<void> deleteSavedVerse(String id) async {
    return _remoteDataSource.deleteSavedVerse(id);
  }

  @override
  Future<void> deleteSavedVerseByVerse({
    required int surahNumber,
    required int verseNumber,
    SavedVerseType? type,
  }) async {
    final typeStr = type == SavedVerseType.bookmark
        ? 'bookmark'
        : (type == SavedVerseType.favorite ? 'favorite' : null);

    return _remoteDataSource.deleteSavedVerseByVerse(
      surahNumber: surahNumber,
      verseNumber: verseNumber,
      type: typeStr,
    );
  }

  @override
  Future<SurahSavedStatus> getSurahSavedStatus(int surahNumber) async {
    return _remoteDataSource.getSurahSavedStatus(surahNumber);
  }
}

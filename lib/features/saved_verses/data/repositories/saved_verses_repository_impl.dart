import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_in_memory_cache_manager.dart';

import '../../domain/entities/saved_verse.dart';
import '../../domain/entities/saved_verses_pagination.dart';
import '../../domain/repositories/saved_verses_repository.dart';
import '../datasources/saved_verses_remote_data_source.dart';
import '../models/requests/create_bookmark_request_model.dart';
import '../models/requests/toggle_favorite_request_model.dart';
import '../models/requests/update_bookmark_note_request_model.dart';

@LazySingleton(as: SavedVersesRepository)
class SavedVersesRepositoryImpl implements SavedVersesRepository {
  static const String _statusPrefix = 'saved:status:';

  final SavedVersesRemoteDataSource _remoteDataSource;
  final QurafyInMemoryCacheManager _cache;

  /// Cache status simpan per surah selama sesi app. Diperbarui setiap toggle,
  /// jadi membuka ulang reader menampilkan penanda favorit/bookmark tanpa
  /// bergantung pada fetch ulang yang bisa balapan atau kosong.
  ///
  /// shortcut: cache tidak di-refresh dari server selama sesi; perubahan dari
  /// perangkat lain baru terlihat setelah app dibuka ulang.
  SavedVersesRepositoryImpl(this._remoteDataSource, this._cache);

  String _statusKey(int surahNumber) => '$_statusPrefix$surahNumber';

  void _updateStatusCache(
    int surahNumber, {
    int? favoriteAdd,
    int? favoriteRemove,
    int? bookmarkAdd,
    int? bookmarkRemove,
  }) {
    final current = _cache.get<SurahSavedStatus>(_statusKey(surahNumber));
    // Belum ada cache untuk surah ini: biarkan fetch berikutnya yang mengisi,
    // supaya cache tidak dibuat parsial (favorit lain bisa hilang).
    if (current == null) return;

    final favorites = current.favorites.toSet();
    final bookmarked = current.bookmarked.toSet();
    if (favoriteAdd != null) favorites.add(favoriteAdd);
    if (favoriteRemove != null) favorites.remove(favoriteRemove);
    if (bookmarkAdd != null) bookmarked.add(bookmarkAdd);
    if (bookmarkRemove != null) bookmarked.remove(bookmarkRemove);

    _cache.put(
      _statusKey(surahNumber),
      SurahSavedStatus(
        surahNumber: surahNumber,
        favorites: favorites.toList()..sort(),
        bookmarked: bookmarked.toList()..sort(),
      ),
    );
  }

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
    final result = await _remoteDataSource.toggleFavorite(
      ToggleFavoriteRequestModel(
        surahNumber: surahNumber,
        verseNumber: verseNumber,
      ),
    );
    _updateStatusCache(surahNumber, favoriteAdd: verseNumber);
    return result;
  }

  @override
  Future<SavedVerse> createBookmark({
    required int surahNumber,
    required int verseNumber,
    required String note,
  }) async {
    final result = await _remoteDataSource.createBookmark(
      CreateBookmarkRequestModel(
        surahNumber: surahNumber,
        verseNumber: verseNumber,
        note: note,
      ),
    );
    _updateStatusCache(surahNumber, bookmarkAdd: verseNumber);
    return result;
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
    await _remoteDataSource.deleteSavedVerse(id);
    // Hapus lewat id tidak membawa surah/ayat, jadi invalidasi seluruh cache.
    _cache.clearPrefix(_statusPrefix);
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

    await _remoteDataSource.deleteSavedVerseByVerse(
      surahNumber: surahNumber,
      verseNumber: verseNumber,
      type: typeStr,
    );

    if (type == SavedVerseType.bookmark) {
      _updateStatusCache(surahNumber, bookmarkRemove: verseNumber);
    } else if (type == SavedVerseType.favorite) {
      _updateStatusCache(surahNumber, favoriteRemove: verseNumber);
    } else {
      _updateStatusCache(
        surahNumber,
        favoriteRemove: verseNumber,
        bookmarkRemove: verseNumber,
      );
    }
  }

  @override
  Future<SurahSavedStatus> getSurahSavedStatus(int surahNumber) async {
    final cached = _cache.get<SurahSavedStatus>(_statusKey(surahNumber));
    if (cached != null) return cached;

    final status = await _remoteDataSource.getSurahSavedStatus(surahNumber);
    _cache.put(_statusKey(surahNumber), status);
    return status;
  }
}

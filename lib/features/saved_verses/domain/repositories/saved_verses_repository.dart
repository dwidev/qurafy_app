import '../entities/saved_verse.dart';
import '../entities/saved_verses_pagination.dart';

abstract class SavedVersesRepository {
  Future<SavedVersesPagination> getSavedVerses({
    SavedVerseType? type,
    int page = 1,
    int limit = 20,
  });

  Future<ToggleFavoriteResult> addFavorite({
    required int surahNumber,
    required int verseNumber,
  });

  Future<SavedVerse> createBookmark({
    required int surahNumber,
    required int verseNumber,
    required String note,
  });

  Future<SavedVerse> updateBookmarkNote({
    required String id,
    required String note,
  });

  Future<void> deleteSavedVerse(String id);

  Future<void> deleteSavedVerseByVerse({
    required int surahNumber,
    required int verseNumber,
    SavedVerseType? type,
  });

  Future<SurahSavedStatus> getSurahSavedStatus(int surahNumber);
}

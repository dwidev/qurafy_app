import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/saved_verse.dart';
import '../../domain/usecases/create_bookmark_use_case.dart';
import '../../domain/usecases/delete_saved_verse_by_verse_use_case.dart';
import '../../domain/usecases/delete_saved_verse_use_case.dart';
import '../../domain/usecases/get_saved_verses_use_case.dart';
import '../../domain/usecases/get_surah_saved_status_use_case.dart';
import '../../domain/usecases/toggle_favorite_use_case.dart';
import '../../domain/usecases/update_bookmark_note_use_case.dart';
import 'saved_verses_event.dart';
import 'saved_verses_state.dart';

@injectable
class SavedVersesBloc extends Bloc<SavedVersesEvent, SavedVersesState> {
  final GetSavedVersesUseCase _getSavedVerses;
  final GetSurahSavedStatusUseCase _getSurahSavedStatus;
  final ToggleFavoriteUseCase _toggleFavorite;
  final CreateBookmarkUseCase _createBookmark;
  final DeleteSavedVerseByVerseUseCase _deleteSavedVerseByVerse;
  final UpdateBookmarkNoteUseCase _updateBookmarkNote;
  final DeleteSavedVerseUseCase _deleteSavedVerse;

  SavedVersesBloc(
    this._getSavedVerses,
    this._getSurahSavedStatus,
    this._toggleFavorite,
    this._createBookmark,
    this._deleteSavedVerseByVerse,
    this._updateBookmarkNote,
    this._deleteSavedVerse,
  ) : super(const SavedVersesInitial()) {
    on<LoadSavedVersesEvent>(_onLoadSavedVerses);
    on<LoadMoreSavedVersesEvent>(_onLoadMoreSavedVerses);
    on<LoadSurahSavedStatusEvent>(_onLoadSurahSavedStatus);
    on<ToggleFavoriteVerseEvent>(_onToggleFavoriteVerse);
    on<CreateBookmarkVerseEvent>(_onCreateBookmarkVerse);
    on<RemoveBookmarkVerseEvent>(_onRemoveBookmarkVerse);
    on<UpdateBookmarkNoteEvent>(_onUpdateBookmarkNote);
    on<DeleteSavedVerseEvent>(_onDeleteSavedVerse);
  }

  Future<void> _onLoadSavedVerses(
    LoadSavedVersesEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    emit(
      SavedVersesLoading(
        currentSurahFavorites: state.currentSurahFavorites,
        currentSurahBookmarks: state.currentSurahBookmarks,
      ),
    );
    final result = await _getSavedVerses(
      GetSavedVersesParams(type: event.type, page: 1, limit: 20),
    );

    result.fold(
      (failure) => emit(
        SavedVersesError(
          failure.message,
          code: failure.code,
          currentSurahFavorites: state.currentSurahFavorites,
          currentSurahBookmarks: state.currentSurahBookmarks,
        ),
      ),
      (pagination) {
        emit(
          SavedVersesLoaded(
            verses: pagination.verses,
            activeFilter: event.type,
            currentPage: pagination.page,
            hasNextPage: pagination.hasNextPage,
            isLoadingMore: false,
            currentSurahFavorites: state.currentSurahFavorites,
            currentSurahBookmarks: state.currentSurahBookmarks,
          ),
        );
      },
    );
  }

  Future<void> _onLoadMoreSavedVerses(
    LoadMoreSavedVersesEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    final current = state;
    if (current is! SavedVersesLoaded ||
        !current.hasNextPage ||
        current.isLoadingMore) {
      return;
    }

    emit(current.copyWith(isLoadingMore: true));
    final nextPage = current.currentPage + 1;

    final result = await _getSavedVerses(
      GetSavedVersesParams(
        type: current.activeFilter,
        page: nextPage,
        limit: 20,
      ),
    );

    result.fold((failure) => emit(current.copyWith(isLoadingMore: false)), (
      pagination,
    ) {
      emit(
        current.copyWith(
          verses: [...current.verses, ...pagination.verses],
          currentPage: pagination.page,
          hasNextPage: pagination.hasNextPage,
          isLoadingMore: false,
        ),
      );
    });
  }

  Future<void> _onLoadSurahSavedStatus(
    LoadSurahSavedStatusEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    final statusResult = await _getSurahSavedStatus(
      GetSurahSavedStatusParams(event.surahNumber),
    );

    statusResult.fold((_) {}, (status) {
      final newFavs = status.favorites.toSet();
      final newBms = status.bookmarked.toSet();
      final favMap = {...state.favoritesBySurah, event.surahNumber: newFavs};
      final bookmarkMap = {
        ...state.bookmarksBySurah,
        event.surahNumber: newBms,
      };

      final current = state;
      if (current is SavedVersesLoaded) {
        emit(
          current.copyWith(
            currentSurahFavorites: newFavs,
            currentSurahBookmarks: newBms,
            favoritesBySurah: favMap,
            bookmarksBySurah: bookmarkMap,
          ),
        );
      } else {
        emit(
          SavedVersesInitial(
            currentSurahFavorites: newFavs,
            currentSurahBookmarks: newBms,
            favoritesBySurah: favMap,
            bookmarksBySurah: bookmarkMap,
          ),
        );
      }
    });
  }

  Future<void> _onToggleFavoriteVerse(
    ToggleFavoriteVerseEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    final isCurrentlyFavorite =
        state.favoritesBySurah[event.surahNumber]?.contains(
          event.verseNumber,
        ) ??
        state.currentSurahFavorites.contains(event.verseNumber);

    if (isCurrentlyFavorite) {
      // 1. Unfavorite: use DELETE /api/v1/saved-verses?surahNumber=X&verseNumber=Y&type=favorite
      final updatedFavs = Set<int>.from(state.currentSurahFavorites)
        ..remove(event.verseNumber);
      final updatedFavMap = _updateStatusMap(
        state.favoritesBySurah,
        event.surahNumber,
        event.verseNumber,
        add: false,
      );

      final current = state;
      if (current is SavedVersesLoaded) {
        final updatedList = current.verses
            .where(
              (v) =>
                  !(v.surahNumber == event.surahNumber &&
                      v.verseNumber == event.verseNumber &&
                      v.type == SavedVerseType.favorite),
            )
            .toList();
        emit(
          current.copyWith(
            currentSurahFavorites: updatedFavs,
            favoritesBySurah: updatedFavMap,
            verses: updatedList,
          ),
        );
      } else {
        emit(
          SavedVersesInitial(
            currentSurahFavorites: updatedFavs,
            currentSurahBookmarks: state.currentSurahBookmarks,
            favoritesBySurah: updatedFavMap,
            bookmarksBySurah: state.bookmarksBySurah,
          ),
        );
      }

      await _deleteSavedVerseByVerse(
        DeleteSavedVerseByVerseParams(
          surahNumber: event.surahNumber,
          verseNumber: event.verseNumber,
          type: SavedVerseType.favorite,
        ),
      );
    } else {
      // 2. Add favorite: use POST /api/v1/saved-verses/favorite
      final updatedFavs = Set<int>.from(state.currentSurahFavorites)
        ..add(event.verseNumber);
      final updatedFavMap = _updateStatusMap(
        state.favoritesBySurah,
        event.surahNumber,
        event.verseNumber,
        add: true,
      );

      final current = state;
      if (current is SavedVersesLoaded) {
        emit(
          current.copyWith(
            currentSurahFavorites: updatedFavs,
            favoritesBySurah: updatedFavMap,
          ),
        );
      } else {
        emit(
          SavedVersesInitial(
            currentSurahFavorites: updatedFavs,
            currentSurahBookmarks: state.currentSurahBookmarks,
            favoritesBySurah: updatedFavMap,
            bookmarksBySurah: state.bookmarksBySurah,
          ),
        );
      }

      final result = await _toggleFavorite(
        ToggleFavoriteParams(
          surahNumber: event.surahNumber,
          verseNumber: event.verseNumber,
        ),
      );

      result.fold(
        (failure) {
          final rollbackFavs = Set<int>.from(state.currentSurahFavorites)
            ..remove(event.verseNumber);
          final rollbackFavMap = _updateStatusMap(
            state.favoritesBySurah,
            event.surahNumber,
            event.verseNumber,
            add: false,
          );
          final cur = state;
          if (cur is SavedVersesLoaded) {
            emit(
              cur.copyWith(
                currentSurahFavorites: rollbackFavs,
                favoritesBySurah: rollbackFavMap,
              ),
            );
          } else {
            emit(
              SavedVersesInitial(
                currentSurahFavorites: rollbackFavs,
                currentSurahBookmarks: state.currentSurahBookmarks,
                favoritesBySurah: rollbackFavMap,
                bookmarksBySurah: state.bookmarksBySurah,
              ),
            );
          }
        },
        (toggleResult) {
          final cur = state;
          if (cur is SavedVersesLoaded && toggleResult.id != null) {
            final exists = cur.verses.any(
              (v) =>
                  v.surahNumber == toggleResult.surahNumber &&
                  v.verseNumber == toggleResult.verseNumber &&
                  v.type == SavedVerseType.favorite,
            );
            if (!exists) {
              final newVerse = SavedVerse(
                id: toggleResult.id!,
                surahNumber: toggleResult.surahNumber,
                verseNumber: toggleResult.verseNumber,
                verseKey:
                    '${toggleResult.surahNumber}:${toggleResult.verseNumber}',
                pageNumber: 1,
                juzNumber: 1,
                surahName: '',
                type: SavedVerseType.favorite,
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );
              emit(cur.copyWith(verses: [newVerse, ...cur.verses]));
            }
          }
        },
      );
    }
  }

  Future<void> _onCreateBookmarkVerse(
    CreateBookmarkVerseEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    final updatedBms = Set<int>.from(state.currentSurahBookmarks)
      ..add(event.verseNumber);
    final updatedBmMap = _updateStatusMap(
      state.bookmarksBySurah,
      event.surahNumber,
      event.verseNumber,
      add: true,
    );
    final current = state;
    if (current is SavedVersesLoaded) {
      emit(
        current.copyWith(
          currentSurahBookmarks: updatedBms,
          bookmarksBySurah: updatedBmMap,
        ),
      );
    } else {
      emit(
        SavedVersesInitial(
          currentSurahFavorites: state.currentSurahFavorites,
          currentSurahBookmarks: updatedBms,
          favoritesBySurah: state.favoritesBySurah,
          bookmarksBySurah: updatedBmMap,
        ),
      );
    }

    final result = await _createBookmark(
      CreateBookmarkParams(
        surahNumber: event.surahNumber,
        verseNumber: event.verseNumber,
        note: event.note,
      ),
    );

    result.fold(
      (failure) {
        final rollbackBms = Set<int>.from(state.currentSurahBookmarks)
          ..remove(event.verseNumber);
        final rollbackBmMap = _updateStatusMap(
          state.bookmarksBySurah,
          event.surahNumber,
          event.verseNumber,
          add: false,
        );
        final cur = state;
        if (cur is SavedVersesLoaded) {
          emit(
            cur.copyWith(
              currentSurahBookmarks: rollbackBms,
              bookmarksBySurah: rollbackBmMap,
            ),
          );
        } else {
          emit(
            SavedVersesInitial(
              currentSurahFavorites: state.currentSurahFavorites,
              currentSurahBookmarks: rollbackBms,
              favoritesBySurah: state.favoritesBySurah,
              bookmarksBySurah: rollbackBmMap,
            ),
          );
        }
      },
      (savedVerse) {
        final cur = state;
        if (cur is SavedVersesLoaded) {
          final filtered = cur.verses
              .where((v) => v.id != savedVerse.id)
              .toList();
          emit(cur.copyWith(verses: [savedVerse, ...filtered]));
        }
      },
    );
  }

  Future<void> _onRemoveBookmarkVerse(
    RemoveBookmarkVerseEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    final updatedBms = Set<int>.from(state.currentSurahBookmarks)
      ..remove(event.verseNumber);
    final updatedBmMap = _updateStatusMap(
      state.bookmarksBySurah,
      event.surahNumber,
      event.verseNumber,
      add: false,
    );
    final current = state;

    if (current is SavedVersesLoaded) {
      final updatedList = current.verses
          .where(
            (v) =>
                !(v.surahNumber == event.surahNumber &&
                    v.verseNumber == event.verseNumber &&
                    v.type == SavedVerseType.bookmark),
          )
          .toList();
      emit(
        current.copyWith(
          currentSurahBookmarks: updatedBms,
          bookmarksBySurah: updatedBmMap,
          verses: updatedList,
        ),
      );
    } else {
      emit(
        SavedVersesInitial(
          currentSurahFavorites: state.currentSurahFavorites,
          currentSurahBookmarks: updatedBms,
          favoritesBySurah: state.favoritesBySurah,
          bookmarksBySurah: updatedBmMap,
        ),
      );
    }

    // Call DELETE /api/v1/saved-verses?surahNumber=X&verseNumber=Y&type=bookmark
    await _deleteSavedVerseByVerse(
      DeleteSavedVerseByVerseParams(
        surahNumber: event.surahNumber,
        verseNumber: event.verseNumber,
        type: SavedVerseType.bookmark,
      ),
    );
  }

  Future<void> _onUpdateBookmarkNote(
    UpdateBookmarkNoteEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    final result = await _updateBookmarkNote(
      UpdateBookmarkNoteParams(id: event.id, note: event.note),
    );

    result.fold(
      (failure) => emit(
        SavedVersesError(
          failure.message,
          code: failure.code,
          currentSurahFavorites: state.currentSurahFavorites,
          currentSurahBookmarks: state.currentSurahBookmarks,
        ),
      ),
      (updated) {
        final current = state;
        if (current is SavedVersesLoaded) {
          final updatedList = current.verses.map((v) {
            return v.id == updated.id ? updated : v;
          }).toList();
          emit(current.copyWith(verses: updatedList));
        }
      },
    );
  }

  Future<void> _onDeleteSavedVerse(
    DeleteSavedVerseEvent event,
    Emitter<SavedVersesState> emit,
  ) async {
    final result = await _deleteSavedVerse(DeleteSavedVerseParams(event.id));

    result.fold(
      (failure) => emit(
        SavedVersesError(
          failure.message,
          code: failure.code,
          currentSurahFavorites: state.currentSurahFavorites,
          currentSurahBookmarks: state.currentSurahBookmarks,
        ),
      ),
      (_) {
        final current = state;
        if (current is SavedVersesLoaded) {
          final updatedList = current.verses
              .where((v) => v.id != event.id)
              .toList();
          emit(current.copyWith(verses: updatedList));
        }
      },
    );
  }

  /// Salinan peta status dengan satu ayat ditambah/dihapus pada satu surah.
  Map<int, Set<int>> _updateStatusMap(
    Map<int, Set<int>> source,
    int surahNumber,
    int verseNumber, {
    required bool add,
  }) {
    final next = Map<int, Set<int>>.from(source);
    final verses = Set<int>.from(next[surahNumber] ?? const <int>{});
    add ? verses.add(verseNumber) : verses.remove(verseNumber);
    next[surahNumber] = verses;
    return next;
  }
}

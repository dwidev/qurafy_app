import 'package:equatable/equatable.dart';

import '../../domain/entities/saved_verse.dart';

abstract class SavedVersesState extends Equatable {
  final Set<int> currentSurahFavorites;
  final Set<int> currentSurahBookmarks;

  /// Status simpan per surah, dipakai layar yang menampilkan lebih dari satu
  /// surah sekaligus (mis. halaman mushaf yang melintasi batas surah).
  final Map<int, Set<int>> favoritesBySurah;
  final Map<int, Set<int>> bookmarksBySurah;

  const SavedVersesState({
    this.currentSurahFavorites = const {},
    this.currentSurahBookmarks = const {},
    this.favoritesBySurah = const {},
    this.bookmarksBySurah = const {},
  });

  @override
  List<Object?> get props => [
    currentSurahFavorites,
    currentSurahBookmarks,
    favoritesBySurah,
    bookmarksBySurah,
  ];
}

class SavedVersesInitial extends SavedVersesState {
  const SavedVersesInitial({
    super.currentSurahFavorites,
    super.currentSurahBookmarks,
    super.favoritesBySurah,
    super.bookmarksBySurah,
  });
}

class SavedVersesLoading extends SavedVersesState {
  const SavedVersesLoading({
    super.currentSurahFavorites,
    super.currentSurahBookmarks,
    super.favoritesBySurah,
    super.bookmarksBySurah,
  });
}

class SavedVersesLoaded extends SavedVersesState {
  final List<SavedVerse> verses;
  final SavedVerseType? activeFilter;
  final int currentPage;
  final bool hasNextPage;
  final bool isLoadingMore;

  const SavedVersesLoaded({
    required this.verses,
    this.activeFilter,
    this.currentPage = 1,
    this.hasNextPage = false,
    this.isLoadingMore = false,
    super.currentSurahFavorites,
    super.currentSurahBookmarks,
    super.favoritesBySurah,
    super.bookmarksBySurah,
  });

  SavedVersesLoaded copyWith({
    List<SavedVerse>? verses,
    SavedVerseType? activeFilter,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoadingMore,
    Set<int>? currentSurahFavorites,
    Set<int>? currentSurahBookmarks,
    Map<int, Set<int>>? favoritesBySurah,
    Map<int, Set<int>>? bookmarksBySurah,
  }) {
    return SavedVersesLoaded(
      verses: verses ?? this.verses,
      activeFilter: activeFilter ?? this.activeFilter,
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentSurahFavorites:
          currentSurahFavorites ?? this.currentSurahFavorites,
      currentSurahBookmarks:
          currentSurahBookmarks ?? this.currentSurahBookmarks,
      favoritesBySurah: favoritesBySurah ?? this.favoritesBySurah,
      bookmarksBySurah: bookmarksBySurah ?? this.bookmarksBySurah,
    );
  }

  List<SavedVerse> get favorites =>
      verses.where((v) => v.type == SavedVerseType.favorite).toList();

  List<SavedVerse> get bookmarks =>
      verses.where((v) => v.type == SavedVerseType.bookmark).toList();

  @override
  List<Object?> get props => [
    verses,
    activeFilter,
    currentPage,
    hasNextPage,
    isLoadingMore,
    currentSurahFavorites,
    currentSurahBookmarks,
    favoritesBySurah,
    bookmarksBySurah,
  ];
}

class SavedVersesError extends SavedVersesState {
  final String message;
  final String? code;

  const SavedVersesError(
    this.message, {
    this.code,
    super.currentSurahFavorites,
    super.currentSurahBookmarks,
    super.favoritesBySurah,
    super.bookmarksBySurah,
  });

  @override
  List<Object?> get props => [
    message,
    code,
    currentSurahFavorites,
    currentSurahBookmarks,
    favoritesBySurah,
    bookmarksBySurah,
  ];
}

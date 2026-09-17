import 'package:equatable/equatable.dart';

import '../../domain/entities/saved_verse.dart';

abstract class SavedVersesState extends Equatable {
  final Set<int> currentSurahFavorites;
  final Set<int> currentSurahBookmarks;

  const SavedVersesState({
    this.currentSurahFavorites = const {},
    this.currentSurahBookmarks = const {},
  });

  @override
  List<Object?> get props => [currentSurahFavorites, currentSurahBookmarks];
}

class SavedVersesInitial extends SavedVersesState {
  const SavedVersesInitial({
    super.currentSurahFavorites,
    super.currentSurahBookmarks,
  });
}

class SavedVersesLoading extends SavedVersesState {
  const SavedVersesLoading({
    super.currentSurahFavorites,
    super.currentSurahBookmarks,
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
  });

  SavedVersesLoaded copyWith({
    List<SavedVerse>? verses,
    SavedVerseType? activeFilter,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoadingMore,
    Set<int>? currentSurahFavorites,
    Set<int>? currentSurahBookmarks,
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
  ];
}

class SavedVersesError extends SavedVersesState {
  final String message;

  const SavedVersesError(
    this.message, {
    super.currentSurahFavorites,
    super.currentSurahBookmarks,
  });

  @override
  List<Object?> get props => [
    message,
    currentSurahFavorites,
    currentSurahBookmarks,
  ];
}

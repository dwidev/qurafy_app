import 'package:equatable/equatable.dart';

import '../../../domain/entities/juz.dart';
import '../../../domain/entities/surah.dart';

abstract class SurahListState extends Equatable {
  const SurahListState();

  @override
  List<Object?> get props => [];
}

class SurahListInitial extends SurahListState {
  const SurahListInitial();
}

class SurahListLoading extends SurahListState {
  const SurahListLoading();
}

class SurahListLoaded extends SurahListState {
  final List<Surah> allSurahs;
  final List<Surah> filteredSurahs;
  final List<Juz> juzList;
  final String searchQuery;
  final int selectedTabIndex;

  const SurahListLoaded({
    required this.allSurahs,
    required this.filteredSurahs,
    required this.juzList,
    this.searchQuery = '',
    this.selectedTabIndex = 0,
  });

  SurahListLoaded copyWith({
    List<Surah>? allSurahs,
    List<Surah>? filteredSurahs,
    List<Juz>? juzList,
    String? searchQuery,
    int? selectedTabIndex,
  }) {
    return SurahListLoaded(
      allSurahs: allSurahs ?? this.allSurahs,
      filteredSurahs: filteredSurahs ?? this.filteredSurahs,
      juzList: juzList ?? this.juzList,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
    );
  }

  @override
  List<Object?> get props => [
    allSurahs,
    filteredSurahs,
    juzList,
    searchQuery,
    selectedTabIndex,
  ];
}

class SurahListError extends SurahListState {
  final String message;

  const SurahListError(this.message);

  @override
  List<Object?> get props => [message];
}

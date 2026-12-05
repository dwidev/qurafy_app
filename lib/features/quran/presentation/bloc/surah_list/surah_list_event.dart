import 'package:equatable/equatable.dart';

abstract class SurahListEvent extends Equatable {
  const SurahListEvent();

  @override
  List<Object?> get props => [];
}

class LoadSurahListEvent extends SurahListEvent {
  const LoadSurahListEvent({required this.language});

  final String language;
}

class SearchSurahEvent extends SurahListEvent {
  final String query;

  const SearchSurahEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class SwitchQuranTabEvent extends SurahListEvent {
  final int tabIndex; // 0: Surah, 1: Juz, 2: Terakhir Baca

  const SwitchQuranTabEvent(this.tabIndex);

  @override
  List<Object?> get props => [tabIndex];
}

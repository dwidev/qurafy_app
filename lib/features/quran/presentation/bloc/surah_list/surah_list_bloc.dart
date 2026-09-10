import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/usecase/usecase.dart';
import '../../../domain/usecases/get_chapters_use_case.dart';
import '../../../domain/usecases/get_juz_list_use_case.dart';
import 'surah_list_event.dart';
import 'surah_list_state.dart';

@injectable
class SurahListBloc extends Bloc<SurahListEvent, SurahListState> {
  final GetChaptersUseCase _getChapters;
  final GetJuzListUseCase _getJuzList;

  SurahListBloc(this._getChapters, this._getJuzList)
    : super(const SurahListInitial()) {
    on<LoadSurahListEvent>(_onLoadSurahList);
    on<SearchSurahEvent>(_onSearchSurah);
    on<SwitchQuranTabEvent>(_onSwitchQuranTab);
  }

  Future<void> _onLoadSurahList(
    LoadSurahListEvent event,
    Emitter<SurahListState> emit,
  ) async {
    emit(const SurahListLoading());

    final chaptersResult = await _getChapters(const NoParams());
    final juzResult = await _getJuzList(const NoParams());

    chaptersResult.fold((failure) => emit(SurahListError(failure.message)), (
      surahs,
    ) {
      final juzList = juzResult.getOrElse((_) => []);
      emit(
        SurahListLoaded(
          allSurahs: surahs,
          filteredSurahs: surahs,
          juzList: juzList,
        ),
      );
    });
  }

  void _onSearchSurah(SearchSurahEvent event, Emitter<SurahListState> emit) {
    if (state is SurahListLoaded) {
      final current = state as SurahListLoaded;
      final query = event.query.trim().toLowerCase();

      if (query.isEmpty) {
        emit(
          current.copyWith(filteredSurahs: current.allSurahs, searchQuery: ''),
        );
        return;
      }

      final filtered = current.allSurahs.where((surah) {
        return surah.name.toLowerCase().contains(query) ||
            surah.translation.toLowerCase().contains(query) ||
            surah.number.toString().contains(query);
      }).toList();

      emit(
        current.copyWith(filteredSurahs: filtered, searchQuery: event.query),
      );
    }
  }

  void _onSwitchQuranTab(
    SwitchQuranTabEvent event,
    Emitter<SurahListState> emit,
  ) {
    if (state is SurahListLoaded) {
      final current = state as SurahListLoaded;
      emit(current.copyWith(selectedTabIndex: event.tabIndex));
    }
  }
}

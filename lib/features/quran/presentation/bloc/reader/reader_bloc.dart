import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/usecases/get_chapter_verses_use_case.dart';
import '../../../domain/usecases/get_juz_verses_use_case.dart';
import '../../../domain/usecases/get_schedule_verses_use_case.dart';
import 'reader_event.dart';
import 'reader_state.dart';

@injectable
class ReaderBloc extends Bloc<ReaderEvent, ReaderState> {
  final GetChapterVersesUseCase _getChapterVerses;
  final GetJuzVersesUseCase _getJuzVerses;
  final GetScheduleVersesUseCase _getScheduleVerses;

  ReaderBloc(
    this._getChapterVerses,
    this._getJuzVerses,
    this._getScheduleVerses,
  ) : super(const ReaderInitial()) {
    on<LoadSurahReaderEvent>(_onLoadSurahReader);
    on<LoadJuzReaderEvent>(_onLoadJuzReader);
    on<LoadScheduleReaderEvent>(_onLoadScheduleReader);
    on<ToggleReaderFocusModeEvent>(_onToggleFocusMode);
  }

  Future<void> _onLoadSurahReader(
    LoadSurahReaderEvent event,
    Emitter<ReaderState> emit,
  ) async {
    emit(const ReaderLoading());
    final result = await _getChapterVerses(event.chapterNumber);
    result.fold(
      (failure) => emit(ReaderError(failure.message)),
      (verses) => emit(ReaderLoaded(verses: verses, title: event.surahName)),
    );
  }

  Future<void> _onLoadJuzReader(
    LoadJuzReaderEvent event,
    Emitter<ReaderState> emit,
  ) async {
    emit(const ReaderLoading());
    final result = await _getJuzVerses(event.juzNumber);
    result.fold(
      (failure) => emit(ReaderError(failure.message)),
      (verses) =>
          emit(ReaderLoaded(verses: verses, title: 'Juz ${event.juzNumber}')),
    );
  }

  Future<void> _onLoadScheduleReader(
    LoadScheduleReaderEvent event,
    Emitter<ReaderState> emit,
  ) async {
    emit(const ReaderLoading());
    final result = await _getScheduleVerses(event.scheduleId);
    result.fold(
      (failure) => emit(ReaderError(failure.message)),
      (scheduleVerses) => emit(
        ReaderLoaded(
          verses: scheduleVerses.verses,
          title: event.title,
          isKhatamMode: true,
          isFocusMode: true,
          nextVerse: scheduleVerses.nextVerse,
        ),
      ),
    );
  }

  void _onToggleFocusMode(
    ToggleReaderFocusModeEvent event,
    Emitter<ReaderState> emit,
  ) {
    if (state is ReaderLoaded) {
      final current = state as ReaderLoaded;
      emit(current.copyWith(isFocusMode: event.isFocus));
    }
  }
}

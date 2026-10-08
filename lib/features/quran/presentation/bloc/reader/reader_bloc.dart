import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../khatam_group/domain/usecases/get_group_slot_reader_range_use_case.dart';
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
  final GetGroupSlotReaderRangeUseCase _getGroupSlotReaderRange;
  int? _chapterNumber;
  int? _recitationId;
  int _nextPage = 1;
  int _requestId = 0;

  ReaderBloc(
    this._getChapterVerses,
    this._getJuzVerses,
    this._getScheduleVerses,
    this._getGroupSlotReaderRange,
  ) : super(const ReaderInitial()) {
    on<LoadSurahReaderEvent>(_onLoadSurahReader);
    on<LoadJuzReaderEvent>(_onLoadJuzReader);
    on<LoadMoreSurahReaderEvent>(_onLoadMoreSurahReader);
    on<LoadScheduleReaderEvent>(_onLoadScheduleReader);
    on<LoadGroupSlotReaderRangeEvent>(_onLoadGroupSlotReaderRange);
    on<ToggleReaderFocusModeEvent>(_onToggleFocusMode);
  }

  Future<void> _onLoadSurahReader(
    LoadSurahReaderEvent event,
    Emitter<ReaderState> emit,
  ) async {
    final requestId = ++_requestId;
    emit(const ReaderLoading());
    _chapterNumber = event.chapterNumber;
    _recitationId = event.recitationId;
    _nextPage = 1;
    final result = await _getChapterVerses(
      GetChapterVersesParams(
        chapterNumber: event.chapterNumber,
        page: 1,
        recitationId: event.recitationId,
      ),
    );
    result.fold(
      (failure) {
        if (requestId == _requestId) emit(ReaderError(failure.message));
      },
      (versePage) {
        if (requestId != _requestId) return;
        _nextPage = versePage.currentPage + 1;
        emit(
          ReaderLoaded(
            verses: versePage.verses,
            title: event.surahName,
            hasNextPage: versePage.hasNextPage,
          ),
        );
      },
    );
  }

  Future<void> _onLoadMoreSurahReader(
    LoadMoreSurahReaderEvent event,
    Emitter<ReaderState> emit,
  ) async {
    final current = state;
    if (current is! ReaderLoaded ||
        !current.hasNextPage ||
        current.isLoadingMore ||
        _chapterNumber == null) {
      return;
    }

    final requestId = _requestId;
    emit(current.copyWith(isLoadingMore: true));
    final result = await _getChapterVerses(
      GetChapterVersesParams(
        chapterNumber: _chapterNumber!,
        page: _nextPage,
        recitationId: _recitationId,
      ),
    );
    result.fold(
      (_) {
        if (requestId == _requestId) {
          emit(current.copyWith(isLoadingMore: false));
        }
      },
      (versePage) {
        if (requestId != _requestId) return;
        _nextPage = versePage.currentPage + 1;
        emit(
          current.copyWith(
            verses: [...current.verses, ...versePage.verses],
            hasNextPage: versePage.hasNextPage,
            isLoadingMore: false,
          ),
        );
      },
    );
  }

  Future<void> _onLoadJuzReader(
    LoadJuzReaderEvent event,
    Emitter<ReaderState> emit,
  ) async {
    final requestId = ++_requestId;
    _chapterNumber = null;
    _recitationId = event.recitationId;
    emit(const ReaderLoading());
    final result = await _getJuzVerses(
      GetJuzVersesParams(
        juzNumber: event.juzNumber,
        recitationId: event.recitationId,
      ),
    );
    result.fold(
      (failure) {
        if (requestId == _requestId) emit(ReaderError(failure.message));
      },
      (verses) {
        if (requestId == _requestId) {
          emit(ReaderLoaded(verses: verses, title: 'Juz ${event.juzNumber}'));
        }
      },
    );
  }

  Future<void> _onLoadScheduleReader(
    LoadScheduleReaderEvent event,
    Emitter<ReaderState> emit,
  ) async {
    final requestId = ++_requestId;
    _chapterNumber = null;
    _recitationId = event.recitationId;
    emit(const ReaderLoading());
    final result = await _getScheduleVerses(
      GetScheduleVersesParams(
        scheduleId: event.scheduleId,
        recitationId: event.recitationId,
      ),
    );
    result.fold(
      (failure) {
        if (requestId == _requestId) emit(ReaderError(failure.message));
      },
      (scheduleVerses) {
        if (requestId == _requestId) {
          emit(
            ReaderLoaded(
              verses: scheduleVerses.verses,
              title: event.title,
              isKhatamMode: true,
              isFocusMode: true,
              nextVerse: scheduleVerses.nextVerse,
            ),
          );
        }
      },
    );
  }

  Future<void> _onLoadGroupSlotReaderRange(
    LoadGroupSlotReaderRangeEvent event,
    Emitter<ReaderState> emit,
  ) async {
    final requestId = ++_requestId;
    _chapterNumber = null;
    _recitationId = event.params.recitationId;
    emit(const ReaderLoading());
    final result = await _getGroupSlotReaderRange(event.params);
    result.fold(
      (failure) {
        if (requestId == _requestId) emit(ReaderError(failure.message));
      },
      (verses) {
        if (requestId == _requestId) {
          emit(
            ReaderLoaded(
              verses: verses,
              title: event.title,
              hasNextPage: false,
              isLoadingMore: false,
            ),
          );
        }
      },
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

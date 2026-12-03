import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/clear_reading_session_draft_use_case.dart';
import '../../domain/usecases/load_reading_session_draft_use_case.dart';
import '../../domain/usecases/save_reading_session_draft_use_case.dart';
import 'reading_session_draft_event.dart';
import 'reading_session_draft_state.dart';

/// Pintu UI ke persistensi draft sesi baca (mushaf fisik & reader digital).
///
/// Shell (`PhysicalTimerShell`, `QfVerseReaderShell`) hanya berbicara ke bloc ini —
/// tidak pernah ke repository/data source secara langsung. Save & clear sengaja
/// tidak mengubah state ke bentuk baru yang berarti: operasinya fire-and-forget
/// dan kegagalannya tidak boleh menjatuhkan sesi baca.
@injectable
class ReadingSessionDraftBloc
    extends Bloc<ReadingSessionDraftEvent, ReadingSessionDraftState> {
  final LoadReadingSessionDraftUseCase _load;
  final SaveReadingSessionDraftUseCase _save;
  final ClearReadingSessionDraftUseCase _clear;

  ReadingSessionDraftBloc(this._load, this._save, this._clear)
    : super(const ReadingSessionDraftInitial()) {
    on<ReadingSessionDraftLoadRequested>(_onLoadRequested);
    on<ReadingSessionDraftSaveRequested>(_onSaveRequested);
    on<ReadingSessionDraftClearRequested>(_onClearRequested);
  }

  Future<void> _onLoadRequested(
    ReadingSessionDraftLoadRequested event,
    Emitter<ReadingSessionDraftState> emit,
  ) async {
    emit(const ReadingSessionDraftLoading());

    final result = await _load(const NoParams());
    result.fold(
      (failure) =>
          emit(ReadingSessionDraftFailure(failure.message, code: failure.code)),
      (draft) => emit(ReadingSessionDraftLoaded(draft)),
    );
  }

  Future<void> _onSaveRequested(
    ReadingSessionDraftSaveRequested event,
    Emitter<ReadingSessionDraftState> emit,
  ) async {
    final result = await _save(event.draft);
    result.fold(
      (failure) =>
          emit(ReadingSessionDraftFailure(failure.message, code: failure.code)),
      (_) => emit(const ReadingSessionDraftSaved()),
    );
  }

  Future<void> _onClearRequested(
    ReadingSessionDraftClearRequested event,
    Emitter<ReadingSessionDraftState> emit,
  ) async {
    final result = await _clear(const NoParams());
    result.fold(
      (failure) =>
          emit(ReadingSessionDraftFailure(failure.message, code: failure.code)),
      (_) => emit(const ReadingSessionDraftCleared()),
    );
  }
}

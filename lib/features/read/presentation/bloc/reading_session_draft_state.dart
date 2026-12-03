import 'package:equatable/equatable.dart';

import '../../../../core/reader/reading_session_draft.dart';

abstract class ReadingSessionDraftState extends Equatable {
  const ReadingSessionDraftState();

  @override
  List<Object?> get props => [];
}

class ReadingSessionDraftInitial extends ReadingSessionDraftState {
  const ReadingSessionDraftInitial();
}

class ReadingSessionDraftLoading extends ReadingSessionDraftState {
  const ReadingSessionDraftLoading();
}

/// Hasil pembacaan draft: `draft` non-null berarti ada sesi yang bisa
/// dipulihkan, null berarti tidak ada (atau rusak).
class ReadingSessionDraftLoaded extends ReadingSessionDraftState {
  final ReadingSessionDraft? draft;

  const ReadingSessionDraftLoaded(this.draft);

  @override
  List<Object?> get props => [draft];
}

class ReadingSessionDraftSaved extends ReadingSessionDraftState {
  const ReadingSessionDraftSaved();
}

class ReadingSessionDraftCleared extends ReadingSessionDraftState {
  const ReadingSessionDraftCleared();
}

class ReadingSessionDraftFailure extends ReadingSessionDraftState {
  final String message;
  final String? code;

  const ReadingSessionDraftFailure(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}

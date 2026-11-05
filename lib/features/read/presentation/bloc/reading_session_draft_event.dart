import 'package:equatable/equatable.dart';

import '../../../../core/reader/reading_session_draft.dart';

abstract class ReadingSessionDraftEvent extends Equatable {
  const ReadingSessionDraftEvent();

  @override
  List<Object?> get props => [];
}

/// Memuat draft sesi tersimpan (untuk menampilkan dialog recovery).
class ReadingSessionDraftLoadRequested extends ReadingSessionDraftEvent {
  const ReadingSessionDraftLoadRequested();
}

/// Menyimpan snapshot sesi baca (saat pause / app ke background).
class ReadingSessionDraftSaveRequested extends ReadingSessionDraftEvent {
  final ReadingSessionDraft draft;

  const ReadingSessionDraftSaveRequested(this.draft);

  @override
  List<Object?> get props => [draft];
}

/// Menghapus draft (saat sesi selesai / dibatalkan).
class ReadingSessionDraftClearRequested extends ReadingSessionDraftEvent {
  const ReadingSessionDraftClearRequested();
}

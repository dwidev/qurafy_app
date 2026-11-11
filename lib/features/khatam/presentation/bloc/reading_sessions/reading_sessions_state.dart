import 'package:equatable/equatable.dart';

import '../../../domain/entities/reading_session.dart';

/// Keadaan riwayat sesi baca — dipakai sheet Khatam personal dan Khatam Bareng.
abstract class ReadingSessionsState extends Equatable {
  const ReadingSessionsState();

  @override
  List<Object?> get props => [];
}

class ReadingSessionsInitial extends ReadingSessionsState {
  const ReadingSessionsInitial();
}

class ReadingSessionsLoading extends ReadingSessionsState {
  const ReadingSessionsLoading();
}

class ReadingSessionsLoaded extends ReadingSessionsState {
  /// Sesi yang diminta, urut `startedAt` naik.
  final List<ReadingSession> sessions;

  const ReadingSessionsLoaded(this.sessions);

  @override
  List<Object?> get props => [sessions];
}

class ReadingSessionsFailed extends ReadingSessionsState {
  const ReadingSessionsFailed();
}

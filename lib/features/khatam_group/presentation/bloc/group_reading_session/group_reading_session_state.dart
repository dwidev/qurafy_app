import 'package:equatable/equatable.dart';

import '../../../domain/entities/group_session_created_result.dart';

/// Keadaan layar penyimpanan sesi baca giliran Estafet.
abstract class GroupReadingSessionState extends Equatable {
  const GroupReadingSessionState();

  @override
  List<Object?> get props => [];
}

class GroupReadingSessionInitial extends GroupReadingSessionState {
  const GroupReadingSessionInitial();
}

class GroupReadingSessionSaving extends GroupReadingSessionState {
  const GroupReadingSessionSaving();
}

class GroupReadingSessionSaved extends GroupReadingSessionState {
  final GroupSessionCreatedResult result;

  const GroupReadingSessionSaved(this.result);

  @override
  List<Object?> get props => [result];
}

class GroupReadingSessionError extends GroupReadingSessionState {
  final String message;

  /// Kode error stabil untuk pemetaan copy di UI.
  final String? code;

  const GroupReadingSessionError(this.message, {this.code});

  @override
  List<Object?> get props => [message, code];
}

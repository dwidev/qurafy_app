import 'package:equatable/equatable.dart';

import '../../../domain/entities/complete_schedule_result.dart';
import '../../../domain/entities/khatam_schedule.dart';
import '../../../domain/entities/reading_session.dart';

abstract class TodayScheduleState extends Equatable {
  const TodayScheduleState();

  @override
  List<Object?> get props => [];
}

class TodayScheduleInitial extends TodayScheduleState {
  const TodayScheduleInitial();
}

class TodayScheduleLoading extends TodayScheduleState {
  const TodayScheduleLoading();
}

class TodayScheduleLoaded extends TodayScheduleState {
  final KhatamSchedule? schedule;

  const TodayScheduleLoaded(this.schedule);

  @override
  List<Object?> get props => [schedule];
}

class TodayScheduleCompleteSuccess extends TodayScheduleState {
  final CompleteScheduleResult result;

  const TodayScheduleCompleteSuccess(this.result);

  @override
  List<Object?> get props => [result];
}

class TodayScheduleError extends TodayScheduleState {
  final String message;

  const TodayScheduleError(this.message);

  @override
  List<Object?> get props => [message];
}

/// Sedang mengirim sesi baca ke server.
class TodayScheduleSaving extends TodayScheduleState {
  const TodayScheduleSaving();
}

/// Sesi baca berhasil disimpan.
class TodayScheduleSessionSaved extends TodayScheduleState {
  /// Response server, membawa `milestone.newlyUnlocked` untuk perayaan.
  final ReadingSession session;

  const TodayScheduleSessionSaved(this.session);

  @override
  List<Object?> get props => [session];
}

/// Gagal menyimpan sesi baca.
class TodayScheduleSessionSaveError extends TodayScheduleState {
  final String message;

  const TodayScheduleSessionSaveError(this.message);

  @override
  List<Object?> get props => [message];
}

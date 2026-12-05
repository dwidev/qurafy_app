import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../domain/entities/complete_schedule_result.dart';
import '../../../domain/entities/pause_reason.dart';
import '../../../domain/entities/reading_session.dart';
import '../../../domain/repositories/khatam_repository.dart';

abstract class KhatamPlanEvent extends Equatable {
  const KhatamPlanEvent();

  @override
  List<Object?> get props => [];
}

class LoadActivePlanOverviewEvent extends KhatamPlanEvent {
  final bool forceRefresh;
  final Completer<void>? completer;
  final String language;

  const LoadActivePlanOverviewEvent({
    this.forceRefresh = false,
    this.completer,
    required this.language,
  });

  @override
  List<Object?> get props => [forceRefresh];
}

class LoadPlanOverviewEvent extends KhatamPlanEvent {
  final String? planId;
  final String language;

  const LoadPlanOverviewEvent({this.planId, required this.language});

  @override
  List<Object?> get props => [planId];
}

/// Mengganti filter timeline.
///
/// [filter] adalah nilai tampilan: `'all'`, `'today'`, `'upcoming'`, atau
/// `'completed'`. Nilai `'today'` diterjemahkan BLoC menjadi `from=today`
/// dengan `status=all` (§3.9) — bukan status jadwal.
class ChangeSchedulesFilterEvent extends KhatamPlanEvent {
  final String filter;

  const ChangeSchedulesFilterEvent(this.filter);

  @override
  List<Object?> get props => [filter];
}

/// Menutup chip "Hari ini": kembali ke seluruh jadwal.
class ClearTodayFilterEvent extends KhatamPlanEvent {
  const ClearTodayFilterEvent();

  @override
  List<Object?> get props => [];
}

class LoadMoreSchedulesEvent extends KhatamPlanEvent {
  const LoadMoreSchedulesEvent();

  @override
  List<Object?> get props => [];
}

class ApplyScheduleCompletedEvent extends KhatamPlanEvent {
  final CompleteScheduleResult result;

  const ApplyScheduleCompletedEvent(this.result);

  @override
  List<Object?> get props => [result];
}

class CreateNewKhatamPlanEvent extends KhatamPlanEvent {
  final CreatePlanParams params;
  final String language;

  const CreateNewKhatamPlanEvent(this.params, {required this.language});

  @override
  List<Object?> get props => [params];
}

class RegenerateKhatamPlanEvent extends KhatamPlanEvent {
  final String planId;
  final String targetDate;
  final RegenerateOperation operation;
  final String language;

  const RegenerateKhatamPlanEvent({
    required this.planId,
    required this.targetDate,
    required this.operation,
    required this.language,
  });

  @override
  List<Object?> get props => [planId, targetDate, operation];
}

enum RegenerateOperation {
  smartRecovery('smart_recovery'),
  targetChange('target_change');

  final String wireValue;

  const RegenerateOperation(this.wireValue);
}

class CancelKhatamPlanEvent extends KhatamPlanEvent {
  final String planId;
  final String language;

  const CancelKhatamPlanEvent(this.planId, {required this.language});

  @override
  List<Object?> get props => [planId];
}

class PauseKhatamPlanEvent extends KhatamPlanEvent {
  final String planId;

  /// Tanggal selesai jeda, inklusif.
  final DateTime endDate;

  /// Satu id untuk seluruh percobaan aksi ini; retry memakai id yang sama.
  final String? requestId;

  /// Alasan menjeda, opsional. Dikirim ke server dan dibaca kembali dari
  /// `plan.pauses[]`, bukan disimpan di state.
  final PauseReason? reason;
  final String? reasonNote;
  final String language;

  const PauseKhatamPlanEvent({
    required this.planId,
    required this.endDate,
    this.requestId,
    this.reason,
    this.reasonNote,
    required this.language,
  });

  @override
  List<Object?> get props => [planId, endDate, requestId, reason, reasonNote];
}

class ResumeKhatamPlanEvent extends KhatamPlanEvent {
  final String planId;
  final String? requestId;
  final String language;

  const ResumeKhatamPlanEvent({
    required this.planId,
    this.requestId,
    required this.language,
  });

  @override
  List<Object?> get props => [planId, requestId];
}

class ClearPlanActionFeedbackEvent extends KhatamPlanEvent {
  const ClearPlanActionFeedbackEvent();

  @override
  List<Object?> get props => [];
}

class PlanCancelledNotificationEvent extends KhatamPlanEvent {
  const PlanCancelledNotificationEvent();

  @override
  List<Object?> get props => [];
}

class ApplyScheduleSessionCreatedEvent extends KhatamPlanEvent {
  final ReadingSession session;

  const ApplyScheduleSessionCreatedEvent(this.session);

  @override
  List<Object?> get props => [session];
}

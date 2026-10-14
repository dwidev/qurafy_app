import 'package:equatable/equatable.dart';

abstract class KhatamArchiveEvent extends Equatable {
  const KhatamArchiveEvent();

  @override
  List<Object?> get props => [];
}

class LoadKhatamArchivesEvent extends KhatamArchiveEvent {
  const LoadKhatamArchivesEvent({this.refresh = false});

  final bool refresh;

  @override
  List<Object?> get props => [refresh];
}

class LoadMoreKhatamArchivesEvent extends KhatamArchiveEvent {
  const LoadMoreKhatamArchivesEvent();
}

class RetryKhatamArchivesEvent extends KhatamArchiveEvent {
  const RetryKhatamArchivesEvent();
}

class RetryMoreKhatamArchivesEvent extends KhatamArchiveEvent {
  const RetryMoreKhatamArchivesEvent();
}

class LoadKhatamArchiveDetailEvent extends KhatamArchiveEvent {
  const LoadKhatamArchiveDetailEvent(this.planId);

  final String planId;

  @override
  List<Object?> get props => [planId];
}

class RetryKhatamArchiveDetailEvent extends KhatamArchiveEvent {
  const RetryKhatamArchiveDetailEvent();
}

class ExportKhatamArchivesEvent extends KhatamArchiveEvent {
  const ExportKhatamArchivesEvent();
}

class ShareKhatamArchiveEvent extends KhatamArchiveEvent {
  const ShareKhatamArchiveEvent(this.planId);

  final String planId;

  @override
  List<Object?> get props => [planId];
}

class ClearKhatamArchiveActionEvent extends KhatamArchiveEvent {
  const ClearKhatamArchiveActionEvent();
}

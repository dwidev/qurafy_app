import 'package:equatable/equatable.dart';

abstract class KhatamArchiveEvent extends Equatable {
  const KhatamArchiveEvent();

  @override
  List<Object?> get props => [];
}

class LoadKhatamArchivesEvent extends KhatamArchiveEvent {
  const LoadKhatamArchivesEvent({this.refresh = false, required this.language});

  final bool refresh;
  final String language;

  @override
  List<Object?> get props => [refresh];
}

class LoadMoreKhatamArchivesEvent extends KhatamArchiveEvent {
  const LoadMoreKhatamArchivesEvent({required this.language});

  final String language;
}

class RetryKhatamArchivesEvent extends KhatamArchiveEvent {
  const RetryKhatamArchivesEvent();
}

class RetryMoreKhatamArchivesEvent extends KhatamArchiveEvent {
  const RetryMoreKhatamArchivesEvent();
}

class LoadKhatamArchiveDetailEvent extends KhatamArchiveEvent {
  const LoadKhatamArchiveDetailEvent(this.planId, {required this.language});

  final String planId;
  final String language;

  @override
  List<Object?> get props => [planId];
}

class RetryKhatamArchiveDetailEvent extends KhatamArchiveEvent {
  const RetryKhatamArchiveDetailEvent();
}

class ExportKhatamArchivesEvent extends KhatamArchiveEvent {
  const ExportKhatamArchivesEvent({required this.language});

  final String language;
}

class ShareKhatamArchiveEvent extends KhatamArchiveEvent {
  const ShareKhatamArchiveEvent(this.planId, {required this.language});

  final String planId;
  final String language;

  @override
  List<Object?> get props => [planId];
}

class ClearKhatamArchiveActionEvent extends KhatamArchiveEvent {
  const ClearKhatamArchiveActionEvent();
}

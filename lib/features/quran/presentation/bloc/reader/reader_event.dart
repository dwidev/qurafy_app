import 'package:equatable/equatable.dart';

import '../../../../khatam_group/domain/usecases/get_group_relay_slot_verses_use_case.dart';

abstract class ReaderEvent extends Equatable {
  const ReaderEvent();

  @override
  List<Object?> get props => [];
}

class LoadSurahReaderEvent extends ReaderEvent {
  final int chapterNumber;
  final String surahName;
  final int? recitationId;
  final String language;

  const LoadSurahReaderEvent({
    required this.chapterNumber,
    required this.surahName,
    this.recitationId,
    required this.language,
  });

  @override
  List<Object?> get props => [chapterNumber, surahName, recitationId];
}

class LoadJuzReaderEvent extends ReaderEvent {
  final int juzNumber;
  final int? recitationId;
  final String language;

  const LoadJuzReaderEvent(
    this.juzNumber, {
    this.recitationId,
    required this.language,
  });

  @override
  List<Object?> get props => [juzNumber, recitationId];
}

class LoadMoreSurahReaderEvent extends ReaderEvent {
  const LoadMoreSurahReaderEvent();
}

class LoadScheduleReaderEvent extends ReaderEvent {
  final String scheduleId;
  final String title;
  final int? recitationId;
  final String language;

  const LoadScheduleReaderEvent({
    required this.scheduleId,
    required this.title,
    this.recitationId,
    required this.language,
  });

  @override
  List<Object?> get props => [scheduleId, title, recitationId];
}

class LoadGroupRelaySlotVersesEvent extends ReaderEvent {
  final GetGroupRelaySlotVersesParams params;
  final String title;
  final String language;

  const LoadGroupRelaySlotVersesEvent({
    required this.params,
    required this.title,
    required this.language,
  });

  @override
  List<Object?> get props => [params, title];
}

class ToggleReaderFocusModeEvent extends ReaderEvent {
  final bool isFocus;

  const ToggleReaderFocusModeEvent(this.isFocus);

  @override
  List<Object?> get props => [isFocus];
}

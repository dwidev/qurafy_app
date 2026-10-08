import 'package:equatable/equatable.dart';

import '../../../../khatam_group/domain/usecases/get_group_slot_reader_range_use_case.dart';

abstract class ReaderEvent extends Equatable {
  const ReaderEvent();

  @override
  List<Object?> get props => [];
}

class LoadSurahReaderEvent extends ReaderEvent {
  final int chapterNumber;
  final String surahName;
  final int? recitationId;

  const LoadSurahReaderEvent({
    required this.chapterNumber,
    required this.surahName,
    this.recitationId,
  });

  @override
  List<Object?> get props => [chapterNumber, surahName, recitationId];
}

class LoadJuzReaderEvent extends ReaderEvent {
  final int juzNumber;
  final int? recitationId;

  const LoadJuzReaderEvent(this.juzNumber, {this.recitationId});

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

  const LoadScheduleReaderEvent({
    required this.scheduleId,
    required this.title,
    this.recitationId,
  });

  @override
  List<Object?> get props => [scheduleId, title, recitationId];
}

class LoadGroupSlotReaderRangeEvent extends ReaderEvent {
  final GetGroupSlotReaderRangeParams params;
  final String title;

  const LoadGroupSlotReaderRangeEvent({
    required this.params,
    required this.title,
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

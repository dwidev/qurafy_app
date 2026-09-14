import 'package:equatable/equatable.dart';

abstract class ReaderEvent extends Equatable {
  const ReaderEvent();

  @override
  List<Object?> get props => [];
}

class LoadSurahReaderEvent extends ReaderEvent {
  final int chapterNumber;
  final String surahName;

  const LoadSurahReaderEvent({
    required this.chapterNumber,
    required this.surahName,
  });

  @override
  List<Object?> get props => [chapterNumber, surahName];
}

class LoadJuzReaderEvent extends ReaderEvent {
  final int juzNumber;

  const LoadJuzReaderEvent(this.juzNumber);

  @override
  List<Object?> get props => [juzNumber];
}

class LoadMoreSurahReaderEvent extends ReaderEvent {
  const LoadMoreSurahReaderEvent();
}

class LoadScheduleReaderEvent extends ReaderEvent {
  final String scheduleId;
  final String title;

  const LoadScheduleReaderEvent({
    required this.scheduleId,
    required this.title,
  });

  @override
  List<Object?> get props => [scheduleId, title];
}

class ToggleReaderFocusModeEvent extends ReaderEvent {
  final bool isFocus;

  const ToggleReaderFocusModeEvent(this.isFocus);

  @override
  List<Object?> get props => [isFocus];
}

import 'package:equatable/equatable.dart';

import '../../domain/entities/saved_verse.dart';

abstract class SavedVersesEvent extends Equatable {
  const SavedVersesEvent();

  @override
  List<Object?> get props => [];
}

class LoadSavedVersesEvent extends SavedVersesEvent {
  final SavedVerseType? type;
  final bool forceRefresh;

  const LoadSavedVersesEvent({this.type, this.forceRefresh = false});

  @override
  List<Object?> get props => [type, forceRefresh];
}

class LoadMoreSavedVersesEvent extends SavedVersesEvent {
  const LoadMoreSavedVersesEvent();
}

class LoadSurahSavedStatusEvent extends SavedVersesEvent {
  final int surahNumber;

  const LoadSurahSavedStatusEvent(this.surahNumber);

  @override
  List<Object?> get props => [surahNumber];
}

class ToggleFavoriteVerseEvent extends SavedVersesEvent {
  final int surahNumber;
  final int verseNumber;

  const ToggleFavoriteVerseEvent({
    required this.surahNumber,
    required this.verseNumber,
  });

  @override
  List<Object?> get props => [surahNumber, verseNumber];
}

class CreateBookmarkVerseEvent extends SavedVersesEvent {
  final int surahNumber;
  final int verseNumber;
  final String note;

  const CreateBookmarkVerseEvent({
    required this.surahNumber,
    required this.verseNumber,
    required this.note,
  });

  @override
  List<Object?> get props => [surahNumber, verseNumber, note];
}

class RemoveBookmarkVerseEvent extends SavedVersesEvent {
  final int surahNumber;
  final int verseNumber;

  const RemoveBookmarkVerseEvent({
    required this.surahNumber,
    required this.verseNumber,
  });

  @override
  List<Object?> get props => [surahNumber, verseNumber];
}

class UpdateBookmarkNoteEvent extends SavedVersesEvent {
  final String id;
  final String note;

  const UpdateBookmarkNoteEvent({required this.id, required this.note});

  @override
  List<Object?> get props => [id, note];
}

class DeleteSavedVerseEvent extends SavedVersesEvent {
  final String id;

  const DeleteSavedVerseEvent(this.id);

  @override
  List<Object?> get props => [id];
}

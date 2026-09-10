import 'package:equatable/equatable.dart';

import '../../../domain/entities/verse.dart';

abstract class ReaderState extends Equatable {
  const ReaderState();

  @override
  List<Object?> get props => [];
}

class ReaderInitial extends ReaderState {
  const ReaderInitial();
}

class ReaderLoading extends ReaderState {
  const ReaderLoading();
}

class ReaderLoaded extends ReaderState {
  final List<Verse> verses;
  final String title;
  final bool isFocusMode;
  final bool isKhatamMode;

  const ReaderLoaded({
    required this.verses,
    required this.title,
    this.isFocusMode = false,
    this.isKhatamMode = false,
  });

  ReaderLoaded copyWith({
    List<Verse>? verses,
    String? title,
    bool? isFocusMode,
    bool? isKhatamMode,
  }) {
    return ReaderLoaded(
      verses: verses ?? this.verses,
      title: title ?? this.title,
      isFocusMode: isFocusMode ?? this.isFocusMode,
      isKhatamMode: isKhatamMode ?? this.isKhatamMode,
    );
  }

  @override
  List<Object?> get props => [verses, title, isFocusMode, isKhatamMode];
}

class ReaderError extends ReaderState {
  final String message;

  const ReaderError(this.message);

  @override
  List<Object?> get props => [message];
}

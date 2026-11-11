import 'package:equatable/equatable.dart';

abstract class TafsirEvent extends Equatable {
  const TafsirEvent();

  @override
  List<Object?> get props => [];
}

/// Muat seluruh sumber tafsir untuk satu ayat.
class LoadTafsirEvent extends TafsirEvent {
  final String verseKey;

  const LoadTafsirEvent(this.verseKey);

  @override
  List<Object?> get props => [verseKey];
}

/// Ganti sumber tafsir yang sedang ditampilkan.
class SelectTafsirSourceEvent extends TafsirEvent {
  final int index;

  const SelectTafsirSourceEvent(this.index);

  @override
  List<Object?> get props => [index];
}

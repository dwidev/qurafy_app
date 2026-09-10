import 'package:equatable/equatable.dart';

class Verse extends Equatable {
  final int id;
  final int verseNumber;
  final String verseKey;
  final String textUthmani;
  final String translation;
  final int pageNumber;
  final int juzNumber;
  final String? audioUrl;

  const Verse({
    required this.id,
    required this.verseNumber,
    required this.verseKey,
    required this.textUthmani,
    required this.translation,
    required this.pageNumber,
    required this.juzNumber,
    this.audioUrl,
  });

  @override
  List<Object?> get props => [
    id,
    verseNumber,
    verseKey,
    textUthmani,
    translation,
    pageNumber,
    juzNumber,
    audioUrl,
  ];
}

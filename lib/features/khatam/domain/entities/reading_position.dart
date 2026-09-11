import 'package:equatable/equatable.dart';

class ReadingPosition extends Equatable {
  final int page;
  final int? surah;
  final int? verse;
  final int? juz;
  final String? surahName;

  const ReadingPosition({
    required this.page,
    this.surah,
    this.verse,
    this.juz,
    this.surahName,
  });

  @override
  List<Object?> get props => [page, surah, verse, juz, surahName];
}

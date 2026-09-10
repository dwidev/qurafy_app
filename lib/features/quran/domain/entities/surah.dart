import 'package:equatable/equatable.dart';

class Surah extends Equatable {
  final int number;
  final String name;
  final String arabicName;
  final String translation;
  final int totalVerses;
  final String revelation;

  const Surah({
    required this.number,
    required this.name,
    required this.arabicName,
    required this.translation,
    required this.totalVerses,
    required this.revelation,
  });

  @override
  List<Object?> get props => [
    number,
    name,
    arabicName,
    translation,
    totalVerses,
    revelation,
  ];
}

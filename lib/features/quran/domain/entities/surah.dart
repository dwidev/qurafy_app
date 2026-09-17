import 'package:equatable/equatable.dart';

class Surah extends Equatable {
  final int number;
  final String name;
  final String arabicName;
  final String translation;
  final String? nameEn;
  final String? nameId;
  final String? translatedNameEn;
  final String? translatedNameId;
  final int totalVerses;
  final String revelation;
  final int? revelationOrder;
  final bool? bismillahPre;

  const Surah({
    required this.number,
    required this.name,
    required this.arabicName,
    required this.translation,
    this.nameEn,
    this.nameId,
    this.translatedNameEn,
    this.translatedNameId,
    required this.totalVerses,
    required this.revelation,
    this.revelationOrder,
    this.bismillahPre,
  });

  @override
  List<Object?> get props => [
    number,
    name,
    arabicName,
    translation,
    nameEn,
    nameId,
    translatedNameEn,
    translatedNameId,
    totalVerses,
    revelation,
    revelationOrder,
    bismillahPre,
  ];
}

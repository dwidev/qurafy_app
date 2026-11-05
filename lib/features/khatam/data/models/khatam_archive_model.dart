import '../../../../core/data/reading_duration_parser.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/entities/khatam_archive.dart';
import 'reading_position_model.dart';

class KhatamStartingSurahModel extends KhatamStartingSurah {
  const KhatamStartingSurahModel({required super.number, required super.name});

  factory KhatamStartingSurahModel.fromJson(Map<String, dynamic> json) {
    return KhatamStartingSurahModel(
      number: json['number'] as int,
      name: json['name'] as String,
    );
  }
}

class KhatamArchiveModel extends KhatamArchive {
  const KhatamArchiveModel({
    required super.planId,
    required super.title,
    required super.startPosition,
    required super.startSource,
    required super.startDate,
    required super.completedAt,
    required super.totalDays,
    required super.totalReading,
    required super.pagesRead,
    required super.startingSurah,
    required super.adjustmentCount,
  });

  factory KhatamArchiveModel.fromJson(Map<String, dynamic> json) {
    final startDate = DateTime.parse(json['startDate'] as String);

    return KhatamArchiveModel(
      planId: json['planId'] as String,
      title: json['title'] as String,
      startPosition: ReadingPositionModel.fromJson(
        json['startPosition'] as Map<String, dynamic>,
      ),
      startSource: json['startSource'] as String,
      startDate: DateTime(startDate.year, startDate.month, startDate.day),
      completedAt: DateTime.parse(json['completedAt'] as String),
      totalDays: json['totalDays'] as int,
      totalReading: readingDurationFromJson(json['totalReading']),
      pagesRead: json['pagesRead'] as int,
      startingSurah: KhatamStartingSurahModel.fromJson(
        json['startingSurah'] as Map<String, dynamic>,
      ),
      adjustmentCount: json['adjustmentCount'] as int?,
    );
  }

  Position get archiveStartPosition => startPosition;
}

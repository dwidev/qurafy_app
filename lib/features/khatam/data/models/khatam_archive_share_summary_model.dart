import '../../../../core/data/reading_duration_parser.dart';
import '../../domain/entities/khatam_archive_share_summary.dart';
import 'khatam_archive_model.dart';

class KhatamArchiveShareSummaryModel extends KhatamArchiveShareSummary {
  const KhatamArchiveShareSummaryModel({
    required super.startDate,
    required super.completedAt,
    required super.totalDays,
    required super.totalReading,
    required super.pagesRead,
    required super.startingSurah,
  });

  factory KhatamArchiveShareSummaryModel.fromJson(Map<String, dynamic> json) {
    final startDate = DateTime.parse(json['startDate'] as String);
    return KhatamArchiveShareSummaryModel(
      startDate: DateTime(startDate.year, startDate.month, startDate.day),
      completedAt: DateTime.parse(json['completedAt'] as String),
      totalDays: json['totalDays'] as int,
      totalReading: readingDurationFromJson(json['totalReading']),
      pagesRead: json['pagesRead'] as int,
      startingSurah: KhatamStartingSurahModel.fromJson(
        json['startingSurah'] as Map<String, dynamic>,
      ),
    );
  }
}

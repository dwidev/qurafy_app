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
    return KhatamArchiveShareSummaryModel(
      startDate: archiveDateOnly(json['startDate']),
      completedAt: archiveDateTime(json['completedAt']),
      totalDays: json['totalDays'] as int,
      totalReading: readingDurationFromJson(json['totalReading']),
      pagesRead: json['pagesRead'] as int,
      startingSurah: KhatamStartingSurahModel.fromJson(
        json['startingSurah'] as Map<String, dynamic>,
      ),
    );
  }
}

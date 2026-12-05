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
    return KhatamArchiveModel(
      planId: json['planId'] as String,
      title: json['title'] as String,
      startPosition: ReadingPositionModel.fromJson(
        json['startPosition'] as Map<String, dynamic>,
      ),
      startSource: json['startSource'] as String,
      startDate: archiveDateOnly(json['startDate']),
      completedAt: archiveDateTime(json['completedAt']),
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

/// Tanggal rusak/kosong dari server jatuh ke epoch (1970-01-01) supaya layar
/// tidak crash dan urutan daftar tidak berubah antar-render.
DateTime archiveDateOnly(Object? value) {
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) return DateTime(1970, 1, 1);
  return DateTime(parsed.year, parsed.month, parsed.day);
}

DateTime archiveDateTime(Object? value) =>
    (value is String ? DateTime.tryParse(value) : null) ??
    DateTime.fromMillisecondsSinceEpoch(0);

/// Untuk field yang memang boleh kosong: tanggal rusak diperlakukan sama
/// seperti tidak ada tanggal.
DateTime? archiveDateTimeOrNull(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

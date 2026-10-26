import '../../../../core/data/reading_duration_parser.dart';
import '../../domain/entities/khatam_archive_day.dart';
import '../../domain/entities/khatam_archive_detail.dart';
import '../../domain/entities/khatam_archive_totals.dart';
import 'khatam_archive_model.dart';
import 'reading_position_model.dart';
import 'schedule_reflection_model.dart';

class KhatamArchiveDetailModel extends KhatamArchiveDetail {
  const KhatamArchiveDetailModel({
    required super.archive,
    required super.readingDays,
    super.prayerDistribution,
    super.totals,
  });

  factory KhatamArchiveDetailModel.fromJson(Map<String, dynamic> json) {
    final readingHistory = json['readingHistory'] as Map<String, dynamic>;
    final rawDays = readingHistory['days'] as List<dynamic>;
    final rawDistribution = json['prayerDistribution'] as Map<String, dynamic>?;
    final rawTotals = json['totals'] as Map<String, dynamic>?;

    return KhatamArchiveDetailModel(
      archive: KhatamArchiveModel.fromJson(
        json['archive'] as Map<String, dynamic>,
      ),
      readingDays: rawDays
          .map(
            (day) =>
                KhatamArchiveDayModel.fromJson(day as Map<String, dynamic>),
          )
          .toList(growable: false),
      // `prayerDistribution` adalah objek ber-key window; urutannya tidak
      // dijamin, jadi kunci diambil eksplisit lalu isinya dipetakan.
      prayerDistribution: rawDistribution == null
          ? const []
          : [
              for (final entry in rawDistribution.values)
                KhatamPrayerWindowStatModel.fromJson(
                  entry as Map<String, dynamic>,
                ),
            ],
      totals: rawTotals == null
          ? null
          : KhatamArchiveTotalsModel.fromJson(rawTotals),
    );
  }
}

class KhatamArchiveDayModel extends KhatamArchiveDay {
  const KhatamArchiveDayModel({
    required super.scheduleId,
    required super.dayNumber,
    required super.scheduledDate,
    required super.startPosition,
    required super.endPosition,
    required super.status,
    required super.sessions,
    super.reflection,
  });

  factory KhatamArchiveDayModel.fromJson(Map<String, dynamic> json) {
    final rawEndPosition = json['endPosition'];
    final rawSessions = json['sessions'] as List<dynamic>;
    final rawReflection = json['reflection'];

    return KhatamArchiveDayModel(
      scheduleId: json['scheduleId'] as String,
      dayNumber: json['dayNumber'] as int,
      scheduledDate: _parseDateOnly(json['scheduledDate'] as String),
      startPosition: ReadingPositionModel.fromJson(
        json['startPosition'] as Map<String, dynamic>,
      ),
      endPosition: rawEndPosition == null
          ? null
          : ReadingPositionModel.fromJson(
              rawEndPosition as Map<String, dynamic>,
            ),
      status: json['status'] as String?,
      sessions: rawSessions
          .map(
            (session) => KhatamArchiveSessionModel.fromJson(
              session as Map<String, dynamic>,
            ),
          )
          .toList(growable: false),
      // Refleksi dihilangkan server (`omitempty`) saat hari itu tidak punya
      // refleksi, jadi `null` adalah keadaan normal — bukan data rusak.
      reflection: rawReflection == null
          ? null
          : ScheduleReflectionModel.fromJson(
              rawReflection as Map<String, dynamic>,
            ).toDomain(),
    );
  }
}

DateTime _parseDateOnly(String value) {
  final date = DateTime.parse(value);
  return DateTime(date.year, date.month, date.day);
}

class KhatamArchiveSessionModel extends KhatamArchiveSession {
  const KhatamArchiveSessionModel({
    required super.sessionId,
    required super.sessionNumber,
    required super.startPosition,
    required super.endPosition,
    required super.startedAt,
    required super.endedAt,
    required super.duration,
    super.prayerWindow,
  });

  factory KhatamArchiveSessionModel.fromJson(Map<String, dynamic> json) {
    final rawEndPosition = json['endPosition'];
    final rawEndedAt = json['endedAt'];

    return KhatamArchiveSessionModel(
      sessionId: json['sessionId'] as String,
      sessionNumber: json['sessionNumber'] as int,
      startPosition: ReadingPositionModel.fromJson(
        json['startPosition'] as Map<String, dynamic>,
      ),
      endPosition: rawEndPosition == null
          ? null
          : ReadingPositionModel.fromJson(
              rawEndPosition as Map<String, dynamic>,
            ),
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: rawEndedAt == null ? null : DateTime.parse(rawEndedAt as String),
      duration: json['duration'] == null
          ? null
          : readingDurationFromJson(json['duration']),
      prayerWindow: json['prayerWindow'] as String?,
    );
  }
}

class KhatamPrayerWindowStatModel extends KhatamPrayerWindowStat {
  const KhatamPrayerWindowStatModel({
    required super.key,
    required super.label,
    required super.sessions,
    required super.seconds,
    required super.pages,
    required super.sessionsPct,
    required super.secondsPct,
  });

  factory KhatamPrayerWindowStatModel.fromJson(Map<String, dynamic> json) {
    return KhatamPrayerWindowStatModel(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      sessions: _asInt(json['sessions']),
      seconds: _asInt(json['seconds']),
      pages: _asInt(json['pages']),
      sessionsPct: _asInt(json['sessionsPct']),
      secondsPct: _asInt(json['secondsPct']),
    );
  }
}

class KhatamArchiveTotalsModel extends KhatamArchiveTotals {
  const KhatamArchiveTotalsModel({
    required super.days,
    required super.completedDays,
    required super.missedDays,
    required super.unrecordedDays,
    required super.sessions,
    required super.totalReading,
    required super.pagesRead,
    required super.reflections,
    required super.avgSession,
    required super.longestSession,
    required super.mostReadWindow,
  });

  factory KhatamArchiveTotalsModel.fromJson(Map<String, dynamic> json) {
    return KhatamArchiveTotalsModel(
      days: _asInt(json['days']),
      completedDays: _asInt(json['completedDays']),
      missedDays: _asInt(json['missedDays']),
      unrecordedDays: _asInt(json['unrecordedDays']),
      sessions: _asInt(json['sessions']),
      totalReading: readingDurationFromJson(json['totalReading']),
      pagesRead: _asInt(json['pagesRead']),
      reflections: _asInt(json['reflections']),
      avgSession: readingDurationFromJson(json['avgSession']),
      longestSession: readingDurationFromJson(json['longestSession']),
      mostReadWindow: json['mostReadWindow'] as String?,
    );
  }
}

/// Angka dari server bisa datang sebagai `int` atau `double`; keduanya
/// dinormalkan ke `int` supaya tipe domain tetap sederhana.
int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

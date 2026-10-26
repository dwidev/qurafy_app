import '../utils/reading_duration.dart';

/// Parser objek durasi terpadu dari wire (contract §3.20 & §8.3).
///
/// Bentuk wire:
/// ```json
/// { "seconds": 900, "minutes": 15, "hours": 0.2 }
/// ```
///
/// Toleran terhadap field yang hilang (fallback 0) sehingga payload parsial
/// tidak membuat parsing gagal. Juga menerima `null` (field `omitempty` yang
/// memang tidak dikirim) dan mengembalikan [ReadingDuration.zero].
///
/// Tidak melakukan konversi satuan apa pun: seluruh nilai berasal dari server.
ReadingDuration readingDurationFromJson(Object? json) {
  if (json is! Map<String, dynamic>) return ReadingDuration.zero;

  final seconds = (json['seconds'] as num?)?.toInt() ?? 0;
  final minutes = (json['minutes'] as num?)?.toInt() ?? 0;
  final hours = (json['hours'] as num?)?.toDouble() ?? 0.0;

  return ReadingDuration(seconds: seconds, minutes: minutes, hours: hours);
}

Map<String, dynamic> readingDurationToJson(ReadingDuration duration) {
  return {
    'seconds': duration.seconds,
    'minutes': duration.minutes,
    'hours': duration.hours,
  };
}

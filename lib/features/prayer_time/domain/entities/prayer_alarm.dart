import 'package:equatable/equatable.dart';

import 'prayer_schedule.dart';

/// Satu alarm waktu sholat yang akan dititipkan ke sistem operasi.
///
/// [id] deterministik dari urutan hari + jenis waktu, sehingga penjadwalan
/// ulang membatalkan dan mengganti alarm yang sama alih-alih menumpuk.
class PrayerAlarm extends Equatable {
  final int id;
  final PrayerType prayer;
  final DateTime time;

  const PrayerAlarm({
    required this.id,
    required this.prayer,
    required this.time,
  });

  @override
  List<Object?> get props => [id, prayer, time];
}

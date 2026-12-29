import 'package:equatable/equatable.dart';

import 'haid_period.dart';

/// Pilihan penyesuaian rencana khatam saat haid selesai.
enum HaidPlanAdjustment {
  /// Target tetap; hari haid libur dan jadwal setelah haid mengikuti tanggal awal.
  keep('keep'),

  /// Target mundur sejumlah durasi haid aktual dan jadwal dibangun ulang.
  shift('shift');

  final String wireValue;

  const HaidPlanAdjustment(this.wireValue);
}

/// Pilihan kapan jadwal khatam dilanjutkan setelah haid selesai.
enum HaidResumeOn {
  today('today'),
  tomorrow('tomorrow');

  final String wireValue;

  const HaidResumeOn(this.wireValue);
}

/// Hasil API selesai haid: periode yang ditutup server.
class HaidEndResult extends Equatable {
  final HaidPeriod period;

  const HaidEndResult({required this.period});

  @override
  List<Object?> get props => [period];
}

/// Perhitungan murni untuk halaman Haid Pause.
///
/// H = tanggal mulai + lama haid - 1. Haid tidak pernah selesai otomatis di H;
/// H hanya perkiraan yang ditampilkan sampai pengguna menekan "Selesai haid".
class HaidPauseCalculator {
  HaidPauseCalculator._();

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Hari ke-N haid aktif, minimal 1.
  static int dayNumber({required DateTime startedOn, required DateTime today}) {
    final diff = dateOnly(today).difference(dateOnly(startedOn)).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  /// Perkiraan tanggal selesai H.
  static DateTime estimatedEnd({
    required DateTime startedOn,
    required int periodLengthDays,
  }) {
    final length = periodLengthDays < 1 ? 1 : periodLengthDays;
    return dateOnly(startedOn).add(Duration(days: length - 1));
  }

  /// Durasi haid aktual termasuk hari pertama dan terakhir.
  static int actualDurationDays({
    required DateTime startedOn,
    required DateTime endedOn,
  }) {
    final diff = dateOnly(endedOn).difference(dateOnly(startedOn)).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  /// Apakah haid selesai lebih cepat dari perkiraan H.
  static bool endsEarlierThanEstimate({
    required DateTime endedOn,
    required DateTime estimatedEnd,
  }) {
    return dateOnly(endedOn).isBefore(dateOnly(estimatedEnd));
  }

  /// Tanggal-tanggal haid (`yyyy-MM-dd`) untuk kalender jejak tilawah.
  ///
  /// Periode selesai memakai `startedOn..endedOn`; periode aktif berjalan dari
  /// `startedOn` sampai hari ini.
  static Set<String> haidDateKeys(List<HaidPeriod> periods, {DateTime? today}) {
    final keys = <String>{};
    final todayDate = dateOnly(today ?? DateTime.now());
    for (final period in periods) {
      final start = dateOnly(period.startedOn);
      final end = period.endedOn == null
          ? todayDate
          : dateOnly(period.endedOn!);
      if (end.isBefore(start)) continue;
      var cursor = start;
      while (!cursor.isAfter(end)) {
        keys.add(dateKey(cursor));
        cursor = cursor.add(const Duration(days: 1));
      }
    }
    return keys;
  }

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

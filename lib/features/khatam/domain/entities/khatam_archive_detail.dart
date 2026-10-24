import 'package:equatable/equatable.dart';

import 'khatam_archive.dart';
import 'khatam_archive_day.dart';
import 'khatam_archive_totals.dart';

class KhatamArchiveDetail extends Equatable {
  const KhatamArchiveDetail({
    required this.archive,
    required this.readingDays,
    this.prayerDistribution = const [],
    this.totals,
  });

  final KhatamArchive archive;
  final List<KhatamArchiveDay> readingDays;

  /// Distribusi bacaan per window sholat. Hanya window yang ada bacaannya;
  /// kosong bila tidak ada sesi.
  final List<KhatamPrayerWindowStat> prayerDistribution;

  /// Total agregat plan. `null` bila server tidak mengirimnya.
  final KhatamArchiveTotals? totals;

  /// Banyak hari yang punya refleksi tersimpan — dihitung sekali per hari.
  int get reflectionCount =>
      totals?.reflections ??
      readingDays.where((day) => day.hasReflection).length;

  @override
  List<Object?> get props => [
    archive,
    readingDays,
    prayerDistribution,
    totals,
  ];
}

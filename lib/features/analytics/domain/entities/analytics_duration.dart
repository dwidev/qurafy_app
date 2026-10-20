import 'package:equatable/equatable.dart';

/// Objek durasi terpadu dari backend personal analytics (contract §8.1 & §8.2).
///
/// Backend mengirim tiga satuan sekaligus sehingga mobile **tidak perlu
/// menghitung konversi apa pun**:
///
/// ```json
/// { "seconds": 900, "minutes": 15, "hours": 0.3 }
/// ```
///
/// - [seconds] = total detik (sumber kebenaran).
/// - [minutes] = `round(seconds/60)`, minimal 1 bila `> 0`.
/// - [hours]   = float **1 desimal** (`round(seconds/3600 * 10)/10`).
///
/// UI yang menampilkan menit memakai [minutes], yang menampilkan jam memakai
/// [hours], dan perhitungan delta persentase memakai [seconds] (presisi penuh).
class AnalyticsDuration extends Equatable {
  final int seconds;
  final int minutes;
  final double hours;

  const AnalyticsDuration({
    required this.seconds,
    required this.minutes,
    required this.hours,
  });

  /// Durasi nol — dipakai sebagai fallback saat field hilang dari payload.
  static const zero = AnalyticsDuration(seconds: 0, minutes: 0, hours: 0);

  @override
  List<Object?> get props => [seconds, minutes, hours];
}

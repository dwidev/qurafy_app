import 'package:equatable/equatable.dart';

class KhatamSchedulesSummary extends Equatable {
  final int total;
  final int upcoming;
  final int completed;

  /// Jumlah hari **mulai hari ini** sampai `targetDate` (§3.5). Inilah batas
  /// atas pagination mode "hari ini" — bukan [total], yang ikut menghitung
  /// hari yang sudah lewat (§3.9).
  final int remaining;

  /// `true` bila `schedules[]` di overview belum memuat seluruh [remaining],
  /// artinya masih ada halaman berikutnya di §3.9. Bernilai `false` saat
  /// `remaining <= 10` karena semuanya sudah dikirim (§3.5).
  final bool hasNext;

  const KhatamSchedulesSummary({
    required this.total,
    required this.upcoming,
    required this.completed,
    this.remaining = 0,
    this.hasNext = false,
  });

  const KhatamSchedulesSummary.zero()
    : total = 0,
      upcoming = 0,
      completed = 0,
      remaining = 0,
      hasNext = false;

  KhatamSchedulesSummary copyWith({
    int? total,
    int? upcoming,
    int? completed,
    int? remaining,
    bool? hasNext,
  }) {
    return KhatamSchedulesSummary(
      total: total ?? this.total,
      upcoming: upcoming ?? this.upcoming,
      completed: completed ?? this.completed,
      remaining: remaining ?? this.remaining,
      hasNext: hasNext ?? this.hasNext,
    );
  }

  @override
  List<Object?> get props => [total, upcoming, completed, remaining, hasNext];
}

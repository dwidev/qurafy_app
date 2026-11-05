import '../../domain/entities/khatam_schedules_summary.dart';

class KhatamSchedulesSummaryModel extends KhatamSchedulesSummary {
  const KhatamSchedulesSummaryModel({
    required super.total,
    required super.upcoming,
    required super.completed,
    super.remaining,
    super.hasNext,
  });

  factory KhatamSchedulesSummaryModel.fromJson(Map<String, dynamic> json) {
    return KhatamSchedulesSummaryModel(
      total: json['total'] as int? ?? 0,
      upcoming: json['upcoming'] as int? ?? 0,
      completed: json['completed'] as int? ?? 0,
      // `remaining`/`hasNext` mengemudikan pagination mode "hari ini" (§3.5).
      // Bila BE belum mengirimnya, `hasNext` jatuh ke `false` sehingga klien
      // berhenti di halaman pertama alih-alih memanggil tanpa henti.
      remaining: json['remaining'] as int? ?? 0,
      hasNext: json['hasNext'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'upcoming': upcoming,
      'completed': completed,
      'remaining': remaining,
      'hasNext': hasNext,
    };
  }
}

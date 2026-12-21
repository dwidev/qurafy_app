import 'package:equatable/equatable.dart';

/// Jenis target rencana tilawah selama bulan Ramadan.
enum RamadanPlanTargetType { juz30, juz15, pages20, custom }

/// Konfigurasi rencana khatam Ramadan pengguna secara lokal.
class RamadanPlanConfig extends Equatable {
  final RamadanPlanTargetType type;
  final int targetJuz;
  final int pagesPerDay;
  final int totalDays;
  final bool isActive;
  final int? startedAtDay;

  const RamadanPlanConfig({
    required this.type,
    required this.targetJuz,
    required this.pagesPerDay,
    this.totalDays = 30,
    this.isActive = false,
    this.startedAtDay,
  });

  /// Total halaman target selama satu bulan Ramadan sesuai porsi harian.
  int get totalTargetPages => pagesPerDay * totalDays;

  /// Estimasi jumlah juz dari total halaman (20 halaman per juz mushaf standar).
  int get estimatedJuz => (totalTargetPages / 20).round().clamp(1, 60);

  /// Membuat salinan konfigurasi rencana dengan perubahan terbatas.
  RamadanPlanConfig copyWith({
    RamadanPlanTargetType? type,
    int? targetJuz,
    int? pagesPerDay,
    int? totalDays,
    bool? isActive,
    int? startedAtDay,
    bool clearStartedAtDay = false,
  }) {
    return RamadanPlanConfig(
      type: type ?? this.type,
      targetJuz: targetJuz ?? this.targetJuz,
      pagesPerDay: pagesPerDay ?? this.pagesPerDay,
      totalDays: totalDays ?? this.totalDays,
      isActive: isActive ?? this.isActive,
      startedAtDay: clearStartedAtDay
          ? null
          : (startedAtDay ?? this.startedAtDay),
    );
  }

  @override
  List<Object?> get props => [
    type,
    targetJuz,
    pagesPerDay,
    totalDays,
    isActive,
    startedAtDay,
  ];
}

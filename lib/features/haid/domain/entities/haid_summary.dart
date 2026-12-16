import 'package:equatable/equatable.dart';

/// Ringkasan prediksi siklus dari server.
///
/// Nilai rata-rata dan tanggal prediksi `null` berarti server belum punya
/// cukup siklus lengkap; klien tidak menghitung prediksi sendiri.
class HaidSummary extends Equatable {
  final int? completedPeriods;
  final int? averageCycleDays;
  final int? averagePeriodDays;
  final DateTime? predictedStartFrom;
  final DateTime? predictedStartTo;
  final String? activePeriodId;

  /// Lama haid efektif dari server (3-10).
  final int? periodLengthDays;

  /// Perkiraan selesai H untuk periode aktif.
  final DateTime? activeExpectedEndOn;

  const HaidSummary({
    this.completedPeriods,
    this.averageCycleDays,
    this.averagePeriodDays,
    this.predictedStartFrom,
    this.predictedStartTo,
    this.activePeriodId,
    this.periodLengthDays,
    this.activeExpectedEndOn,
  });

  static const HaidSummary empty = HaidSummary();

  @override
  List<Object?> get props => [
    completedPeriods,
    averageCycleDays,
    averagePeriodDays,
    predictedStartFrom,
    predictedStartTo,
    activePeriodId,
    periodLengthDays,
    activeExpectedEndOn,
  ];
}

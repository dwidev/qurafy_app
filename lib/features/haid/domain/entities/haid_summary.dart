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

  const HaidSummary({
    this.completedPeriods,
    this.averageCycleDays,
    this.averagePeriodDays,
    this.predictedStartFrom,
    this.predictedStartTo,
    this.activePeriodId,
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
  ];
}

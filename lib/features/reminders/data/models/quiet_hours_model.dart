import '../../domain/entities/quiet_hours.dart';

class QuietHoursModel extends QuietHours {
  const QuietHoursModel({
    super.enabled,
    super.startMinutes,
    super.endMinutes,
    super.startTime,
    super.endTime,
  });

  factory QuietHoursModel.fromJson(Map<String, dynamic> json) {
    return QuietHoursModel(
      enabled: json['enabled'] as bool? ?? false,
      startMinutes: _toMinutes(json['startMinutes']) ?? 0,
      endMinutes: _toMinutes(json['endMinutes']) ?? 0,
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
    );
  }

  /// Nilai dikirim server sebagai bilangan bulat; toleransi terhadap angka
  /// berbentuk lain hanya untuk membaca, bukan untuk menebak field yang tidak
  /// ada di kontrak.
  static int? _toMinutes(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}

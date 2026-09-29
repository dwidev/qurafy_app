import 'package:equatable/equatable.dart';

/// Jendela jam tenang: rentang waktu ketika pengingat tidak boleh dikirim.
///
/// Rentang boleh melewati tengah malam (`startMinutes` lebih besar dari
/// `endMinutes`), jadi perbandingan "berada di dalam jam tenang" tidak bisa
/// memakai operator pembanding biasa.
class QuietHours extends Equatable {
  final bool enabled;

  /// Menit sejak tengah malam lokal, 0–1439.
  final int startMinutes;
  final int endMinutes;

  /// Jam mulai/selesai dalam bentuk "HH:mm" seperti yang dikirim server.
  final String startTime;
  final String endTime;

  const QuietHours({
    this.enabled = false,
    this.startMinutes = 0,
    this.endMinutes = 0,
    this.startTime = '',
    this.endTime = '',
  });

  static const QuietHours disabled = QuietHours();

  /// Menit bebas per hari di luar jam tenang. Dipakai untuk mencocokkan UI
  /// dengan aturan server: jam tenang wajib menyisakan minimal 240 menit.
  int get freeMinutesPerDay {
    if (!enabled) return 1440;
    final length = (endMinutes - startMinutes + 1440) % 1440;
    return 1440 - length;
  }

  /// Apakah [minutes] jatuh di dalam jam tenang. Rentang boleh melewati
  /// tengah malam, jadi perbandingannya bukan pembanding biasa.
  bool containsMinutes(int minutes) {
    if (!enabled || startMinutes == endMinutes) return false;

    final value = minutes % 1440;
    if (startMinutes < endMinutes) {
      return value >= startMinutes && value < endMinutes;
    }
    return value >= startMinutes || value < endMinutes;
  }

  /// Jam kirim bulat terdekat dari [hour] yang tidak berada di dalam jam
  /// tenang.
  ///
  /// `sendHour` hanya punya ketelitian jam, sedangkan waktu yang ditawarkan
  /// server bisa menit-menitan (mis. 04:30). Menawarkan angkanya apa adanya
  /// lalu mengirim `04` akan membentur jam tenang lagi, jadi yang dicari di
  /// sini adalah jam bulat terdekat yang benar-benar bisa dikirim.
  int nearestAllowedSendHour(int hour) {
    if (!containsMinutes(hour * 60)) return hour % 24;

    for (var step = 1; step <= 24; step++) {
      final later = (hour + step) % 24;
      if (!containsMinutes(later * 60)) return later;

      final earlier = (hour - step + 24) % 24;
      if (!containsMinutes(earlier * 60)) return earlier;
    }

    return hour % 24;
  }

  QuietHours copyWith({
    bool? enabled,
    int? startMinutes,
    int? endMinutes,
    String? startTime,
    String? endTime,
  }) {
    return QuietHours(
      enabled: enabled ?? this.enabled,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
    );
  }

  @override
  List<Object?> get props => [
    enabled,
    startMinutes,
    endMinutes,
    startTime,
    endTime,
  ];
}

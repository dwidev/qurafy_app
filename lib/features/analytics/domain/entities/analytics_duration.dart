import '../../../../core/utils/reading_duration.dart';

/// Objek durasi terpadu dari backend personal analytics.
///
/// Bentuk, satuan, dan aturan pembulatannya identik dengan [ReadingDuration] —
/// lihat dokumentasi di sana. Tipe ini dipertahankan sebagai nama domain
/// analytics supaya pemakaian di fitur ini terbaca sesuai konteksnya, dan agar
/// analitik tetap bisa bergerak sendiri bila bentuk wire-nya berubah.
///
/// Ringkasnya: [seconds] adalah sumber kebenaran, [minutes] dan [hours] sudah
/// dibulatkan server, dan klien **tidak** melakukan konversi apa pun.
class AnalyticsDuration extends ReadingDuration {
  const AnalyticsDuration({
    required super.seconds,
    required super.minutes,
    required super.hours,
  });

  /// Durasi nol — `static` tidak diwarisi dari induk, jadi dideklarasikan ulang
  /// di sini agar `AnalyticsDuration.zero` tetap bisa dipakai seperti semula.
  static const zero = AnalyticsDuration(seconds: 0, minutes: 0, hours: 0);
}

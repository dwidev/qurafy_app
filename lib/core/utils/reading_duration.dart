import 'package:equatable/equatable.dart';

/// Objek durasi terpadu dari backend (`docs/api-contract.md`).
///
/// Backend mengirim tiga satuan sekaligus sehingga mobile **tidak perlu
/// menghitung konversi apa pun**:
///
/// ```json
/// { "seconds": 900, "minutes": 15, "hours": 0.2 }
/// ```
///
/// Aturan pembulatan (ditetapkan contract, bukan dihitung ulang di klien):
///
/// - [seconds] = total detik, sumber kebenaran, tidak pernah dibulatkan.
/// - [minutes] = `round(seconds / 60)`, **tanpa** aturan minimum 1 menit.
/// - [hours]   = `round(minutes / 60)`, float 1 desimal — diturunkan dari
///   [minutes], bukan dari [seconds], agar keduanya tidak pernah bertentangan.
///
/// ## Membaca nilai ini
///
/// - Tampilan menit memakai [minutes]; tampilan jam memakai [hours].
/// - Perhitungan yang butuh presisi (delta persentase, penjumlahan) memakai
///   [seconds].
/// - **Jangan** menyimpulkan "ada aktivitas" dari [minutes] > 0: bacaan di
///   bawah 30 detik menghasilkan `minutes: 0`. Gunakan [isNotEmpty] atau
///   bandingkan [seconds] > 0.
///
/// Karena seluruh satuan dikirim server, klien tidak boleh memakai `.ceil()`
/// atau pembulatan sendiri — hasilnya akan berbeda dari angka yang dilihat
/// pengguna di layar lain.
class ReadingDuration extends Equatable {
  final int seconds;
  final int minutes;
  final double hours;

  const ReadingDuration({
    required this.seconds,
    required this.minutes,
    required this.hours,
  });

  /// Durasi nol — dipakai sebagai fallback saat field hilang dari payload.
  static const zero = ReadingDuration(seconds: 0, minutes: 0, hours: 0);

  /// `true` bila ada aktivitas terukur, walau kurang dari satu menit.
  bool get isNotEmpty => seconds > 0;

  bool get isEmpty => seconds <= 0;

  /// Angka menit untuk ditampilkan. Server sudah membulatkan; klien hanya
  /// meneruskan. Bacaan <30 detik tampil `0` sesuai contract.
  String get minutesLabel => '$minutes';

  @override
  List<Object?> get props => [seconds, minutes, hours];
}

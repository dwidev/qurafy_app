import 'save_context.dart';

/// Membangun [SaveContext] dari durasi berjalan sebuah sesi baca.
///
/// Sesi baca tidak mencatat jam mulai saat pengguna membuka reader — ia hanya
/// menghitung detik berjalan. Jam mulai direkonstruksi saat menyimpan, dengan
/// `mulai = sekarang - durasi`. Rumus itu sebelumnya disalin di empat tempat
/// (shell reader, shell timer fisik, controller sesi, halaman reader grup);
/// helper ini menjadikannya satu titik yang bisa diuji.
///
/// **Kenapa ini penting.** Server memakai `startedAt` sebagai penentu
/// `activityDate` — hari tempat sesi dicatat untuk streak dan bar analytics
/// (`docs/api-contract.md` §3.20.20). `startedAt` yang salah berarti sesi
/// masuk ke hari yang salah, dan itu tidak bisa diperbaiki lagi setelah
/// tersimpan.
///
/// **Bahaya sebenarnya adalah jam mundur, bukan jam maju.** `secondsElapsed`
/// dihitung `Stopwatch`/`Timer` yang **monoton** — ia tak peduli jam dinding.
/// `startedAt` direkonstruksi dari jam dinding. Begitu jam perangkat mundur
/// sejak sesi dimulai (sinkronisasi NTP, pengguna mengubah jam, perpindahan
/// zona), `sekarang - durasi` **terlalu jauh ke belakang**: sesi 10 menit yang
/// dimulai pukul 10:00 dan disimpan pukul 10:10 akan tampak dimulai pukul
/// 08:10 bila jam mundur 2 jam. Sesi itu lalu tercatat di hari yang salah.
///
/// Karena itu jam mulai diikat ke rentang yang masuk akal:
///
/// - **Tidak boleh lebih tua dari [earliestPossible]** — momen paling awal
///   sesi ini mungkin dimulai (saat proses/aplikasi mulai hidup). Ini penjepit
///   utama untuk jam mundur.
/// - **Tidak boleh lebih baru dari [now]** — sesi tak bisa dimulai di masa
///   depan. Menjaga [startedAtFrom] tetap aman meski dipanggil tanpa
///   [earliestPossible].
///
/// **Sesi lintas tengah malam sengaja tidak diubah.** Membaca 23:50–00:10
/// menghasilkan `startedAt` kemarin dan `endedAt` hari ini. Itu memang
/// perilaku yang diinginkan: sesi dihitung milik **hari mulai**, konsisten
/// dengan `startedAt` sebagai penentu `activityDate`. [earliestPossible]
/// biasanya `null` (tanpa batas) supaya perilaku ini utuh — isi hanya bila
/// pemanggil memang punya acuan proses yang andal.
class ReadingSessionStartTime {
  ReadingSessionStartTime._();

  /// [now] adalah saat sesi disimpan; [secondsElapsed] durasi berjalan;
  /// [earliestPossible] opsional, momen paling awal sesi ini mungkin dimulai.
  ///
  /// Bila [earliestPossible] berada **setelah** [now] (jam mundur bertingkat,
  /// atau pemanggil salah memberi acuan), batas "tak boleh melewati [now]"
  /// yang menang — hasilnya [now], bukan [earliestPossible]. Sesi berdurasi
  /// nol lebih baik daripada sesi yang berakhir sebelum ia dimulai.
  static DateTime startedAtFrom({
    required DateTime now,
    required int secondsElapsed,
    DateTime? earliestPossible,
  }) {
    final elapsed = Duration(seconds: secondsElapsed < 0 ? 0 : secondsElapsed);
    var startedAt = now.subtract(elapsed);

    // Jam mundur → rekonstruksi tergelincir ke belakang. Tarik maju ke batas
    // bawah yang masih masuk akal.
    if (earliestPossible != null && startedAt.isBefore(earliestPossible)) {
      startedAt = earliestPossible;
    }
    // Sesi tak bisa dimulai di masa depan — invariant keras, menang atas
    // `earliestPossible`.
    if (startedAt.isAfter(now)) return now;
    return startedAt;
  }

  /// [SaveContext] yang jam mulainya sudah dijepit.
  ///
  /// [assemble] dipanggil dengan `startedAt` yang sudah aman dan `endedAt`
  /// yang sama dengan [now]; `durationSeconds` tetap dilaporkan apa adanya
  /// oleh pemanggil ([secondsElapsed]), sebab durasi yang dilaporkan tidak
  /// perlu diubah — hanya jam mulai yang boleh dijepit.
  static SaveContext build({
    required DateTime now,
    required int secondsElapsed,
    DateTime? earliestPossible,
    required SaveContext Function(DateTime startedAt, DateTime endedAt)
    assemble,
  }) {
    return assemble(
      startedAtFrom(
        now: now,
        secondsElapsed: secondsElapsed,
        earliestPossible: earliestPossible,
      ),
      now,
    );
  }
}

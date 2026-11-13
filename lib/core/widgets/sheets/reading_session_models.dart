import 'package:flutter/foundation.dart';

/// Satu baris di [ReadingSessionsSheet] — bentuk **netral** yang sama untuk
/// Khatam personal maupun Khatam Bareng.
///
/// Diambil dari keputusan desain: sheet riwayat sesi adalah satu widget, dan
/// perbedaan antar-fitur berhenti di sini. Pemanggil memetakan datanya sendiri
/// (sesi personal atau sesi porsi grup) menjadi [ReadingSessionItem]; widget
/// tidak tahu — dan tidak perlu tahu — dari endpoint mana angka itu berasal.
class ReadingSessionItem {
  /// Nomor urut tampil (`#1`, `#2`, …).
  final int sessionNumber;

  /// Rentang waktu lokal, mis. `08:00 – 08:10`.
  final String timeRange;

  final int durationMinutes;

  /// Uraian posisi awal & akhir, mis. `Hal 3 (Al-Baqarah: 21)`.
  final String startPositionText;
  final String endPositionText;

  /// Aksi bagikan untuk sesi ini. `null` → baris tampil tanpa tombol bagikan.
  final VoidCallback? onShare;

  const ReadingSessionItem({
    required this.sessionNumber,
    required this.timeRange,
    required this.durationMinutes,
    required this.startPositionText,
    required this.endPositionText,
    this.onShare,
  });
}

/// Ringkasan besar di kepala sheet ("Total waktu" & "Terakhir dibaca").
///
/// Dikirim pemanggil dari data yang **sudah** ia miliki, sehingga sheet bisa
/// langsung berisi isi tanpa menunggu jaringan. Ini juga satu-satunya isi yang
/// tetap tampil bila daftar rinci gagal dimuat.
class ReadingSessionSummary {
  /// Jumlah sesi menurut server. Dipakai badge kepala sheet supaya angka tetap
  /// benar walau daftar rinci gagal dimuat atau belum tiba.
  final int sessionCount;

  /// Total menit baca. Pakai angka yang sudah dibulatkan server bila ada —
  /// jangan menjumlah ulang tiap sesi, karena hasilnya bisa berbeda dari angka
  /// di kartu jadwal untuk durasi yang sama.
  final int totalDurationMinutes;

  /// Teks posisi terakhir dibaca. `null` → sheet menampilkan "-".
  final String? lastReadPositionText;

  const ReadingSessionSummary({
    required this.sessionCount,
    required this.totalDurationMinutes,
    this.lastReadPositionText,
  });
}

/// Isi satu porsi/jadwal yang sedang dilihat riwayatnya.
class ReadingSessionSubject {
  /// Nomor hari jadwal (dipakai bila [subtitle] tidak diisi).
  final int dayNumber;

  /// Judul rentang bacaan, mis. `Al-Baqarah 21 – 40`.
  final String title;

  const ReadingSessionSubject({required this.dayNumber, required this.title});
}

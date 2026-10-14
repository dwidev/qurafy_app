import 'package:flutter/foundation.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// SEED SEMENTARA — HAPUS SAAT API SUDAH MENGIRIM `prayerDistribution`.
///
/// Seksi **"Waktu tilawah grup"** membaca sebaran jam sesi baca grup dari
/// `prayerDistribution`. Karena API belum mengirimnya, [dummyPrayerDistribution]
/// mengisi data palsu (hanya di debug) supaya tampilan bisa dinilai.
/// ─────────────────────────────────────────────────────────────────────────

/// Sebaran **jam sesi baca grup** dummy menurut waktu sholat.
///
/// Meniru `prayerDistribution` yang nanti dihitung server dari `startedAt`
/// sesi asli (§3.20.20). Polanya sengaja menyerupai kebiasaan nyata (subuh &
/// isya paling ramai, dhuha & malam paling sepi) agar tampilan bisa dinilai.
/// Hapus bersama berkas ini saat API mengirim `prayerDistribution`.
Map<String, dynamic> dummyPrayerDistribution() => const {
  'subuh': 14,
  'dhuha': 2,
  'dzuhur': 6,
  'ashar': 5,
  'maghrib': 8,
  'isya': 12,
  'night': 3,
};

/// Apakah seed dummy dipakai.
///
/// `true` hanya di mode debug — build rilis tak pernah memakai data palsu.
bool get useDummyWeeklyActivity => kDebugMode;

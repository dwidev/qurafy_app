import 'package:flutter/foundation.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// SEED SEMENTARA — HAPUS SAAT API SUDAH MENGIRIM MENIT PER HARI.
///
/// Seksi **"Aktivitas mingguan"** membaca menit membaca grup dari
/// `weeklyActivity[].groupDurationMinutes`. Karena API belum mengirim menit
/// untuk rentang penuh (baru minggu terkini), grafiknya hanya menampilkan
/// sebagian hari.
///
/// Selama pengembangan UI, [dummyWeeklyActivity] mengisi 4 minggu data palsu
/// supaya tampilan bisa dinilai. Cara melepasnya nanti cukup:
///   1. Hapus berkas ini.
///   2. Hapus pemanggilan di `group_analytics_model.dart` (§fromJson).
/// Tak ada widget yang bergantung pada berkas ini.
/// ─────────────────────────────────────────────────────────────────────────

/// Nama hari Indonesia singkat, sejajar dengan urutan Senin→Minggu.
const List<String> _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

/// Banyak minggu data dummy (termasuk minggu terkini sebagai yang terakhir).
const int _dummyWeekCount = 4;

/// Pola menit grup per hari (Senin→Minggu), dibalik bergilir per minggu agar
/// tiap minggu terlihat berbeda — termasuk ada minggu sepi & minggu ramai.
const List<List<int>> _dummyMinutePatterns = [
  [18, 24, 0, 32, 40, 12, 6],
  [0, 15, 28, 0, 22, 35, 9],
  [30, 0, 0, 12, 26, 44, 20],
  [22, 35, 18, 0, 30, 15, 8],
];

/// Menghasilkan baris `weeklyActivity` dummy (menit grup per hari) untuk
/// [_dummyWeekCount] minggu terakhir, relatif terhadap [today] (default: hari
/// ini). Minggu mengikuti aturan Senin sebagai awal minggu.
///
/// Nilai pribadi ([personalDurationMinutes] dsb.) sengaja 0 karena seksi yang
/// disasar hanya memakai angka grup; biarkan apa adanya agar tak mengarang
/// data di panel lain.
List<Map<String, dynamic>> dummyWeeklyActivity({DateTime? today}) {
  final now = today ?? DateTime.now();
  final monday = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: now.weekday - 1));

  final bars = <Map<String, dynamic>>[];
  for (var w = 0; w < _dummyWeekCount; w++) {
    // w = 0 → minggu paling lama, w = _dummyWeekCount-1 → minggu terkini.
    final weekStart = monday.subtract(
      Duration(days: 7 * (_dummyWeekCount - 1 - w)),
    );
    final pattern = _dummyMinutePatterns[w % _dummyMinutePatterns.length];
    for (var d = 0; d < 7; d++) {
      final date = weekStart.add(Duration(days: d));
      // Jangan tampilkan hari di masa depan (termasuk hari ini tetap boleh).
      if (date.isAfter(DateTime(now.year, now.month, now.day))) continue;
      bars.add({
        'day': _dayLabels[d],
        'date': date.toIso8601String(),
        'personalDurationMinutes': 0,
        'groupDurationMinutes': pattern[d],
        'personalPagesRead': 0,
        'groupPagesRead': 0,
        'isToday':
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day,
      });
    }
  }
  return bars;
}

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

/// Apakah seed dummy menit mingguan dipakai.
///
/// `true` hanya di mode debug — build rilis tak pernah memakai data palsu.
bool get useDummyWeeklyActivity => kDebugMode;

# Roadmap Perbaikan Sebelum Rilis Android

Sumber: audit kode 5 Des 2026 (app saja). Rujukan nomor temuan mengikuti laporan audit.
Status dokumen: rencana, belum ada perbaikan yang dikerjakan.

## Cara membaca

- **P0 = blocker.** Rilis tidak boleh jalan sebelum selesai.
- **P1 = wajib sebelum rilis.** Boleh dikerjakan paralel dengan uji manual.
- **P2 = setelah rilis.** Tidak menghalangi, tapi mudah dikerjakan sambil menyentuh area yang sama.
- Setiap fase punya **gerbang**: syarat yang harus hijau sebelum lanjut.

Catatan: API produksi memang belum disediakan. Itu bukan cacat kode, jadi statusnya keputusan rilis (0.1), bukan perbaikan. Yang tetap wajib di kode adalah 0.2 — memastikan build prod tidak bisa lahir dengan konfigurasi kosong.

## Fase 0 — Blocker (target: 1–2 hari kerja, di luar perbaikan DNS)

| # | Tugas | File | Perkiraan | Selesai bila |
|---|---|---|---|---|
| 0.1 | **Keputusan rilis, bukan bug:** API prod memang belum ada | infra (bukan repo) | — | Ada keputusan tertulis: tunda rilis sampai API prod siap, atau rilis dengan backend yang sudah ada (UAT) dan terima risikonya |
| 0.2 | Gagalkan build prod bila konfigurasi kosong | `android/app/build.gradle.kts` (dekat pemeriksaan keystore), `lib/core/constants/app_env.dart` | 0,5 jam | `--flavor prod` tanpa `.env.prod` gagal build dengan pesan jelas |
| 0.3 | Sembunyikan entri Mode Hafalan sampai backend siap | `lib/features/home/presentation/widgets/dashboard_shortcut_menu.dart` | 1 jam | Menu tidak menampilkan Hifz; route tetap ada untuk pengembangan |
| 0.4 | Sesi berakhir → kembali ke layar masuk | `lib/core/network/auth_interceptor.dart`, `lib/features/auth/presentation/bloc/` | 0,5 hari | Refresh gagal memicu logout terlihat, bukan error tersebar. **Selesai:** termasuk perbaikan susulan — hanya 400/401/403 yang mengakhiri sesi; 5xx dan gangguan jaringan tidak menghapus token |
| 0.5 | Beresi satu error analyze di test | `test/features/khatam/presentation/widgets/plan_timeline_header_test.dart` | 15 menit | `flutter analyze` bersih |
| 0.6 | CI: jalankan analyze + test di setiap PR | `.github/workflows/` (workflow baru) | 2 jam | PR gagal bila analyze/test merah |

Gerbang fase 0: app prod bisa dibuka dan login; `flutter analyze` bersih; workflow CI menolak PR merah.

## Fase 1 — Sebelum rilis (target: 4–6 hari kerja)

| # | Tugas | Alasan singkat | File utama | Perkiraan |
|---|---|---|---|---|
| 1.1 | Bereskan 218 test merah | Suite merah = tidak ada jaring pengaman | tersebar (mulai dari `test/features/khatam/`, `test/core/network/`) | 1–2 hari |
| 1.2 | Lepas `localizedCopy()` dari Bloc/Cubit | 36 pemanggilan di 15 file (22 di Bloc/Cubit, 14 di service/penjadwal notifikasi); penyebab utama test merah | `lib/features/**/bloc|*cubit*` | 1–2 hari |
| 1.3 | Persist hitungan zikir | Hitungan hilang saat app ditutup | `lib/features/zikir/` | 0,5 hari |
| 1.4 | Pindahkan init non-kritis setelah frame pertama | Startup menahan UI pada 8 panggilan platform | `lib/main.dart` | 1 hari |
| 1.5 | `cacheWidth`/`cacheHeight` untuk avatar | Foto profil didecode penuh di lingkaran 36 px | `group_analytics_page.dart`, `home_screen.dart`, `settings_widgets.dart` | 0,5 hari |
| 1.6 | Segarkan zona waktu saat berubah | `_cachedTimezone` statis seumur proses | `timezone_interceptor.dart` | 0,5 hari |
| 1.7 | `tryParse` untuk tanggal dari server | Format berubah = layar crash | model khatam arsip + habit | 0,5 hari |
| 1.9 | Alarm mengikuti zona waktu baru saat app resume | `main.dart` memasang `tz.setLocalLocation` sekali saat startup, sedangkan 1.6 hanya menyegarkan header `X-Timezone`. Akibatnya alarm sholat dan pengingat habit memakai zona lama untuk jadwal berikutnya setelah pengguna berpindah zona. Perlu bandingkan zona platform dengan yang terpasang saat resume, dan hanya menjadwalkan ulang bila berbeda. Butuh uji manual di perangkat | `main.dart`, `prayer_time` alarm source, `habit_tracker` reminder | 0,5 hari |
| 1.8 | Segarkan teks notifikasi saat bahasa berganti | Pengingat habit yang sudah terjadwal tetap memakai teks bahasa lama sampai layar habit dibuka; nama kanal adhan/habit juga tertinggal. Alarm sholat sendiri sudah aman (dijadwalkan ulang lewat `AdhanLoadRequested`) | `habit_tracker` scheduler, `prayer_time`/habit notification channel | 0,5 hari |

## Cara mengerjakan 1.1 (diputuskan 5 Des 2026)

1.1 dikerjakan **per akar masalah, bukan per file test**, dengan urutan ini:

1. **Harness test** (selesai di branch `fix/release-hardening-phase-1-tests`): satu helper `test/support/localized_test_app.dart` dipakai 27 file. Tanpa delegate l10n, `AppLocalizations.of(context)!` melempar null-check dan kegagalannya menutupi masalah lain.
2. **Bloc/Cubit yang membaca bahasa lewat GetIt** (22 pemanggilan). Ini bukan pekerjaan test: 100 kegagalan hilang karena dependensinya dihapus, bukan karena test didaftarkan ke container. Mendaftarkan GetIt di test justru mengunci pola yang mau dibuang.
3. **Ekspektasi basi**: pisahkan dua jenis. (a) perilaku sengaja berubah — test yang menyesuaikan, mis. default bahasa English dan kode `QURAN_PAGE_OUT_OF_RANGE` yang tetap dipakai; (b) perilaku yang berubah tanpa keputusan — putuskan dulu mana yang benar, jangan menyamakan test dengan kode begitu saja.
4. **Sisa yang belum jelas akarnya**: jalankan ulang, kelompokkan, laporkan sebelum menyentuh.
5. **Penjadwal notifikasi** (14 pemanggilan di luar Bloc) menyusul sebagai PR terpisah, karena bahasanya harus dioper saat penjadwalan, bukan dibaca dari preferensi.

Aturan mutu yang tidak boleh dilanggar:

- Dilarang membuat test hijau dengan `skip`, `expect(true)`, menghapus assertion, atau memperlebar matcher tanpa alasan tertulis.
- Setiap kelompok perbaikan harus menyebut sebabnya: bug nyata, perilaku yang sengaja berubah, atau harness yang kurang.
- Tidak ada perilaku produksi yang diubah hanya agar test lulus.
- Verifikasi memakai scope (`flutter test test/<area>`), bukan seluruh suite (AGENTS.md §5.1).
- Gerbang test di CI baru dinyalakan setelah 1.1 dan 1.2 sama-sama hijau.

Gerbang fase 1:
- `flutter analyze` bersih, `flutter test` **semua hijau**.
- Uji manual di device: login/logout, mode pesawat, buka Reader, share kartu, alarm sholat, ganti bahasa id/en.
- Naikkan `version:` di `pubspec.yaml` (checklist rilis §1).

## Urutan pengerjaan satu per satu (diputuskan 5 Des 2026)

Satu item selesai dan merge dulu, baru item berikutnya dimulai. Tidak ada dua item berjalan bersamaan, supaya PR kecil, konflik minim, dan tiap perubahan bisa dinilai sendiri.

| Urutan | Item | Alasan ada di posisi ini |
|---|---|---|
| 1 | 1.2 lalu 1.1 (test suite) | Sedang berjalan. Semua item lain lebih aman dikerjakan setelah suite hijau, karena test adalah satu-satunya cara memastikan perubahan kecil tidak merusak yang lain |
| 2 | 1.3 Zikir persist | Kehilangan data user, perubahan paling kecil dan terisolasi |
| 3 | 1.7 `tryParse` tanggal | Crash layar karena data, dampak besar dengan diff kecil |
| 4 | 1.5 Avatar `cacheWidth` | Memori dan jank, tidak mengubah logika |
| 5 | 1.6 Zona waktu | Kebenaran tanggal; menyentuh interceptor jaringan |
| 6 | 1.8 Notifikasi bahasa + 14 `localizedCopy` | Butuh 1.2 selesai karena sumber bahasanya sama |
| 7 | 1.9 Alarm ikut zona baru | Baru, menyusul 1.8: 1.6 hanya menyegarkan header, bukan `tz.local` yang dipakai menjadwalkan alarm |
| 8 | 1.4 Startup | Paling berisiko: mengubah urutan inisialisasi `main.dart`, butuh uji manual perangkat |
| 9 | 2.1–2.5 | Housekeeping, tidak menghalangi rilis |

Aturan per item: satu PR, `flutter analyze` bersih, test pada scope yang berubah hijau, dan laporan singkat berisi sebab perubahan. Merge hanya setelah owner melihat hasilnya bila item menyentuh perilaku user.

## Fase 2 — Setelah rilis (target: 1 hari, bisa dicicil)

| # | Tugas | Catatan |
|---|---|---|
| 2.1 | Hapus `StorageKeys.tokenExpiresAt` atau pakai untuk cek kedaluwarsa proaktif | Sekarang ditulis, tidak pernah dibaca |
| 2.2 | Bersihkan rekaman hifz di folder temp | `hifz_recitation_<timestamp>.m4a` tidak pernah dihapus |
| 2.3 | Ketatkan `QurafyInMemoryCacheManager.get<T>` | Cast buta melempar `TypeError` bila tipe berbeda |
| 2.6 | Tampilkan snackbar saat porsi grup dibagikan ulang | `MyGroupLoaded.message` sekarang dihapus karena tidak ada widget yang membacanya. Niat fiturnya tetap: kunci `khatamGroup:portionsRecalculated` sudah ada dan tinggal ditampilkan di `khatam_group_home_page` |
| 2.4 | Tinjau 9 `catch (_) {}` | Khususnya `home_screen.dart:102` yang menelan error Bloc |

## Urutan yang disarankan

1. 0.1 dan 0.2 (infra + guard) — tanpa ini tidak ada gunanya menguji hal lain.
2. 0.3, 0.4, 0.5 (kecil, cepat, dampak besar).
3. 0.6 lalu 1.1 — CI dulu, baru bereskan test; kalau dibalik, perbaikan test tidak terjaga.
4. 1.2 setelah 1.1 selesai, karena keduanya menyentuh file yang sama.
5. 1.3–1.7 dikerjakan paralel.
6. 2.x kapan saja setelah rilis.

## Yang sengaja tidak termasuk

- Perbaikan workflow Android UAT (`Already watching path .../android`). Sudah dimatikan lewat PR #29; dibuka lagi setelah penyebabnya diperbaiki.
- Audit backend, aturan Play Console, dan pengukuran performa di device.
- Persatuan "satu sumber ayat harian" (desain tersimpan di `docs/daily-verse-unified-design.md`).

## Temuan tambahan (5 Des 2026, saat memeriksa jalur bahasa)

- Alarm sholat sudah dijadwalkan ulang saat bahasa berganti (`AdhanLoadRequested` di `main.dart`), jadi teksnya tidak basi.
- Pengingat habit **tidak** dijadwalkan ulang saat bahasa berganti; teks disimpan saat dijadwalkan (`matchDateTimeComponents.time`), dan sync hanya jalan saat layar habit dibuka atau habit diubah. Masuk item 1.8.
- Nama/deskripsi kanal notifikasi Android untuk adhan dan habit dibuat sekali dengan penjaga `_initialized`, jadi bisa tertinggal di bahasa lama sampai proses app mati. Kanal reminder dan system aman karena dibuat ulang saat bahasa berganti. Masuk item 1.8.

## Risiko rencana

- 1.1 dan 1.2 saling bergantung; estimasi bisa melebar bila ternyata banyak test menguji perilaku yang memang sengaja berubah (mis. default bahasa Inggris).
- 0.1 bisa menjadi penentu tanggal rilis: selama API prod belum ada, build prod hanya bisa diuji terhadap backend UAT — dan itu keputusan produk, bukan pekerjaan teknis.
- Tanpa API prod, rilis ke Play hanya mungkin bila backend yang dipakai memang sudah dilindungi TLS, punya kapasitas, dan disetujui untuk melayani user publik. Kalau tidak, fase 0 dan 1 bisa selesai tetapi rilis tetap menunggu infra.

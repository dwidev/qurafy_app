# Berkas audio adzan

| Berkas | Format | Dipakai |
| --- | --- | --- |
| `adhan_full.m4a` | 2 menit 59 detik, AAC mono 96 kbps | Pemutaran adzan penuh saat aplikasi terbuka, dan bunyi notifikasi Android (`android/app/src/main/res/raw/adhan_full.m4a`) |
| `ios/Runner/adhan_29s.wav` | 29 detik, PCM 16-bit mono 22,05 kHz | Bunyi notifikasi iOS, dibundel langsung di target Xcode Runner (Copy Bundle Resources) |

`android/app/src/main/res/raw/keep.xml` menahan `res/raw/adhan_full` dari
resource shrinker build rilis. Tanpa berkas itu, bunyi hilang di APK rilis dan
plugin melaporkan `invalid_sound` sehingga notifikasi jatuh ke senyap.

`adhan_29s.wav` diambil dari 29 detik pertama `adhan_full.m4a` (setelah 0,45
detik hening). Sengaja 29 detik, bukan 30: batas iOS 30 detik dan pembulatan
durasi bisa membuat berkas tepat 30,000 detik diabaikan tanpa pesan error.
Format PCM (bukan IMA4) dipilih karena paling kompatibel untuk bunyi notifikasi.

Sumber dan lisensi:

- **Ahmed al-Imadi – Adhan**, dari item Internet Archive
  [Adhan Notifications](https://archive.org/details/adhan.notifications),
  ditandai **Public Domain Mark 1.0**
  (<https://creativecommons.org/publicdomain/mark/1.0/>).
  Rekaman dipilih karena paling bersih di antara kandidat: noise floor −65 dB,
  tanpa clipping, 44,1 kHz.
- Atribusi ditampilkan di layar Pengaturan → Suara adzan.

Bila rekaman diganti, perbarui: tabel ini, atribusi di layar pengaturan,
`docs/adhan.md` §3.5, dan `ios/Runner/adhan_29s.wav`.

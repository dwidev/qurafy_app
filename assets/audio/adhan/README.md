# Berkas audio adzan

| Berkas | Format | Dipakai |
| --- | --- | --- |
| `adhan_full.m4a` | 2 menit 12 detik, AAC stereo 96 kbps (sumber 22,05 kHz) | Pemutaran adzan penuh saat aplikasi terbuka, dan bunyi notifikasi Android (`android/app/src/main/res/raw/adhan_full.m4a`) |
| `ios/Runner/adhan_29s.wav` | 29 detik, PCM 16-bit mono 22,05 kHz | Bunyi notifikasi iOS, dibundel langsung di target Xcode Runner (Copy Bundle Resources) |

`android/app/src/main/res/raw/keep.xml` menahan `res/raw/adhan_full` dari
resource shrinker build rilis. Tanpa berkas itu, bunyi hilang di APK rilis dan
plugin melaporkan `invalid_sound` sehingga notifikasi jatuh ke senyap.

`adhan_29s.wav` diambil dari 29 detik pertama `adhan_full.m4a` (setelah 0,45
detik hening). Sengaja 29 detik, bukan 30: batas iOS 30 detik dan pembulatan
durasi bisa membuat berkas tepat 30,000 detik diabaikan tanpa pesan error.
Format PCM (bukan IMA4) dipilih karena paling kompatibel untuk bunyi notifikasi.

Sumber dan lisensi:

- **Nasser al-Qatami – Adhan**, dari item Internet Archive
  [Adhan Notifications](https://archive.org/details/adhan.notifications),
  ditandai **Public Domain Mark 1.0**
  (<https://creativecommons.org/publicdomain/mark/1.0/>).
- Atribusi ditampilkan di layar Pengaturan → Suara adzan.

Foto qari di banner (`assets/images/adhan/nasser_al_qatami.jpg`) berasal dari
Wikimedia Commons, [صورة شخصية الشيخ ناصر القطامي.jpg](https://commons.wikimedia.org/wiki/File:صورة_شخصية_الشيخ_ناصر_القطامي.jpg),
karya Ayman dhū alghiná, lisensi **CC BY-SA 4.0**
(<https://creativecommons.org/licenses/by-sa/4.0/>). Di-crop persegi dan
diperkecil ke 512×512.

Bila rekaman diganti, perbarui: tabel ini, atribusi di layar pengaturan,
`docs/adhan.md` §3.5, `ios/Runner/adhan_29s.wav`, dan foto di
`assets/images/adhan/`.

# Store listing — Qurafy (Android)

Dokumen kerja untuk mengisi Play Console. Semua teks di bawah sudah dihitung
terhadap batas karakter Play. Salin apa adanya, jangan menambah klaim yang tidak
ada di aplikasi.

## Identitas

| Kolom | Isi | Batas |
| --- | --- | --- |
| Nama app | Qurafy: Quran, Khatam, Hafalan | 30 karakter |
| Kategori | Books & Reference (alternatif: Education) | — |
| Tag | Quran, Islam, habit tracker | — |
| Email kontak | `salam@qurafy.site` | wajib aktif dipantau |
| Situs web | https://www.qurafy.site | opsional |
| Kebijakan privasi | https://www.qurafy.site/privacy | sudah aktif (200) |

## Deskripsi singkat

```
Baca Quran, susun rencana khatam, jaga jadwal tilawah harian.
```

## Deskripsi lengkap

```
Qurafy adalah tempat tenang untuk membaca Al-Qur'an, dengan rencana yang jelas dan progres yang terlihat. Bukan pengganti mushaf, tapi pendamping harian supaya tilawah tidak berhenti di hari pertama.

BACA
• Mushaf lengkap 30 juz dengan terjemahan
• Audio dari qari pilihan
• Tafsir per ayat dan penanda bacaan terakhir
• Simpan ayat untuk dibuka lagi kapan saja

KHATAM
• Susun rencana khatam dengan target harian yang masuk akal
• Progres per juz dan per hari, terlihat dalam satu layar
• Smart Recovery: kalau tertinggal, jadwal disesuaikan tanpa memulai dari nol
• Khatam grup untuk keluarga atau majelis, dengan progres bersama

KEBIASAAN DAN PENGINGAT
• Pengingat tilawah harian yang bisa diatur jamnya
• Ringkasan mingguan untuk melihat ritme bacaan
• Jadwal sholat dan arah kiblat memakai lokasi perangkat

DZIKIR DAN INSPIRASI
• Dzikir harian dengan penghitung
• Kategori inspirasi berisi ayat pilihan untuk dibaca singkat di sela hari

PRIVASI
• Tanpa iklan
• Lokasi hanya dipakai untuk jadwal sholat dan kiblat, tidak disimpan untuk iklan
• Data bacaan milik Anda dan bisa dihapus dari dalam aplikasi

Qurafy bisa dipakai tanpa akun. Akun diperlukan hanya kalau ingin menyinkronkan progres antar perangkat atau ikut khatam grup.
```

## Aset grafis

| Aset | Ukuran | Status |
| --- | --- | --- |
| Ikon app | 512 × 512 PNG, tanpa transparansi | belum dibuat dari aset app |
| Feature graphic | 1024 × 500 PNG/JPG | belum |
| Tangkapan layar ponsel | minimal 2, disarankan 6–8 | belum |
| Tangkapan layar tablet | opsional | belum |

Tangkapan layar yang disarankan, berurutan: beranda progres tilawah, mushaf
dengan audio, halaman rencana khatam, khatam grup, ringkasan mingguan.

## App content yang menyertai listing

| Form | Isi |
| --- | --- |
| Kebijakan privasi | URL di atas |
| Akses app | App bisa dipakai tanpa akun, tapi sediakan satu akun demo untuk reviewer karena ada fitur sinkronisasi |
| Iklan | Tidak ada iklan |
| Rating konten | Isi keagamaan, tanpa kekerasan atau konten dewasa |
| Data safety | Lokasi (perkiraan + presisi) dan informasi perangkat; Crashlytics untuk laporan crash. Mikrofon TIDAK dideklarasikan karena izinnya tidak diminta di build rilis |
| Target audiens | 13+ (bukan anak-anak) |

## Yang harus diverifikasi sebelum unggah

1. Audio latar belakang: di daftar fitur Pro ada `backgroundAudio`, tapi penagihan belum aktif. Pastikan apakah build pertama memutarnya di latar belakang untuk semua pengguna; kalau tidak, teks listing tidak boleh menjanjikannya.
2. Khatam grup: pastikan bisa dibuka pengguna baru tanpa akun khusus.
3. Mode hafalan: sudah disembunyikan untuk rilis pertama (rute hanya aktif saat debug). Jangan menambahkannya kembali ke listing sebelum fiturnya memakai data nyata.
4. Kunci aplikasi (focus lock): kartunya tampil dengan label Segera hadir dan tidak bisa dinyalakan, jadi tidak boleh disebut sebagai fitur yang bisa dipakai. Izinnya juga tidak diminta di build rilis.

## Yang belum diputuskan

- Harga dan produk langganan Pro: ditunda, jadi belum disebut di listing.
- Fitur yang dijual sebagai Pro bisa berubah; listing tidak boleh menyebut "gratis selamanya".

## Aturan penulisan

1. Jangan menulis klaim yang tidak bisa dibuktikan ("terbaik", "paling lengkap").
2. Jangan menyebut kata "gratis tanpa batas" selama langganan masih direncanakan.
3. Nama app di listing sama dengan nama di perangkat: Qurafy.
4. Setiap perubahan fitur yang terlihat pengguna wajib disusul pembaruan listing.

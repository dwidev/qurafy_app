# Changelog

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/).
Versi mengikuti `version:` di `pubspec.yaml` (`X.Y.Z+N`), dan tag git selalu `v<versi>`.

## [Unreleased]

## [1.0.0+4] - belum dirilis

Rilis pertama Android (Qurafy). Isi utama: khatam plan dan sesi bacaan, mushaf dan
tilawah, pengingat waktu sholat dan habit, grup khatam, analitik, kartu bagikan,
katalog Inspiration, serta penyimpanan hitungan zikir.

Perbaikan sebelum rilis pertama:

- Sesi berakhir kini mengembalikan pengguna ke layar masuk, dan kegagalan 5xx atau
  gangguan jaringan tidak lagi menghapus token.
- Hitungan zikir tersimpan dan tetap utuh setelah app ditutup atau di-background.
- Tanggal dari server tidak lagi menjatuhkan layar bila formatnya tidak terduga.
- Avatar didecode sesuai ukuran tampil, bukan ukuran asli.
- Zona waktu disegarkan saat app kembali ke depan; alarm sholat dan pengingat habit
  diselaraskan hanya bila zona benar-benar berubah.
- Notifikasi mengikuti bahasa aktif, termasuk nama kanal Android, tanpa membuat kanal
  duplikat.
- Startup tidak lagi menahan layar pertama pada izin notifikasi, FCM, dan audio.
- Kartu bagikan memakai varian teks yang sesuai font sehingga tidak muncul glif aneh.
- Label ganda di analitik grup dan dialog hapus grup diperbaiki.

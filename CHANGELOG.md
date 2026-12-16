# Changelog

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/).
Versi mengikuti `version:` di `pubspec.yaml` (`X.Y.Z+N`), dan tag git selalu `v<versi>`.

## [Unreleased]

## [1.0.0+11] - belum dirilis

Onboarding profil (target bacaan harian, gender, efek Jumat), tracker haid
dengan data di server (prompt hari haid, edit/hapus siklus, pengingat salat
dan puasa berhenti saat haid, rencana khatam terjeda/target bergeser), serta
kartu jadwal Terlewat menampilkan rentang sesi terakhir.

## [1.0.0+6] - belum dirilis

Build uji IAP (paket prod, backend UAT) dengan perbaikan login Google: `serverClientId`
diberikan ke Google Sign-In supaya Android mengembalikan idToken yang dibutuhkan
Firebase Auth.

## [1.0.0+5] - belum dirilis

Build uji IAP, bukan rilis pengguna: paket produksi `app.qurafy.quran` dengan
`BASE_URL` diarahkan ke backend UAT, supaya pembelian Play Billing bisa diuji
license tester sebelum production. Isi fitur sama dengan 1.0.0+4.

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

# Changelog

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/).
Versi mengikuti `version:` di `pubspec.yaml` (`X.Y.Z+N`), dan tag git selalu `v<versi>`.

## [Unreleased]

## [1.0.1+16] - belum dirilis

Perbaikan iOS: kembalikan FlutterSecureStorage ke Keychain default
(`KeychainAccessibility.unlocked`) karena `first_unlock_this_device`
menyebabkan `CACHE_ERROR`/login gagal di iOS.

## [1.0.0+15] - belum dirilis

Build ulang setelah pembaruan secret Basic Auth prod di CI: APK/AAB prod
memakai APP_KEY/APP_SECRET yang cocok dengan BASIC_AUTH_USER/PASSWORD backend
v0.0.3. Tidak ada perubahan fitur.

## [1.0.0+14] - belum dirilis

Cabut izin Advertising ID (`com.google.android.gms.permission.AD_ID`) dari
manifest rilis karena Qurafy tidak memakai iklan/ID iklan; deklarasi "Tidak
menggunakan ID iklan" di Play Console menjadi sesuai.

## [1.0.0+13] - belum dirilis

Rilis perdana Qurafy: onboarding profil, tracker haid server (Haid Pause,
pilihan target khatam), pencapaian reaktif + seluruh redesign badge milestone
(Juz, Khatam emas, Activity, Istiqamah, Special, Qurafy Pro), perbaikan
keamanan app (logout membersihkan draft/zikir/history, iOS Keychain
this-device, WebView legal allowlist), binding IAP Apple, serta penghapusan
izin foreground location geolocator; FocusGuardService ditunda ke rilis
berikutnya.

## [1.0.0+12] - belum dirilis

Rilis produksi pertama Qurafy.

Onboarding profil (target bacaan harian, gender, efek Jumat), tracker haid
dengan data di server (Haid Pause, selesai haid dengan pilihan tetap/mundurkan
target khatam, pengingat salat dan puasa berhenti saat haid), pencapaian
reaktif tanpa restart dan reset antar akun, redesign seluruh badge milestone
(Juz 1-30, Khatam 1-10 emas, Activity 1-1000, Istiqamah 10-100, koleksi
Ramadan, Special) termasuk badge Qurafy Pro yang diselaraskan di semua
permukaan, serta perbaikan tema Pro kembali ke default saat langganan
berakhir dan layout reveal/share di layar kecil.

## [1.0.0+11] - dipakai build sebelumnya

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

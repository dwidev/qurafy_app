# Distribusi Android (UAT & Prod)

Build yang dibagikan selalu build **release** (R8 aktif), bukan debug.

## UAT — Firebase App Distribution

### 1. Prasyarat di Firebase Console

1. Project `qurafy-e9796` → **App Distribution** → *Get started*.
2. Tab **Testers & Groups** → buat grup `testers` → tambahkan email penguji.
3. App ID Android UAT: `1:399626238775:android:894babd4ff2d6317f138b2`
   (juga ada di `android/app/src/uat/google-services.json`).

### 2. Daftarkan SHA-1 build release

Build release UAT ditandatangani upload keystore (`~/.keys/qurafy-release.jks`),
bukan debug keystore. Tanpa langkah ini Google Sign-In di build UAT gagal dengan
`ApiException: 10`.

Project settings → Your apps → Android `uat.app.qurafy.quran` → **Add fingerprint**:

```
SHA-1:   94:60:56:4F:B7:7F:0F:7C:33:4C:38:24:C1:30:82:5B:DB:36:9A:D3
SHA-256: FC:D4:62:2B:03:E4:F7:12:3F:E1:59:01:45:40:91:61:A7:6B:48:7D:17:DF:EA:23:3D:14:2F:3A:2A:E7:06:2D
```

Lalu unduh ulang `google-services.json` → `android/app/src/uat/`.

### 3. Login sekali per mesin

Fastlane memanggil Firebase CLI (`npx firebase-tools`), jadi autentikasinya milik
Firebase CLI:

```bash
npx --yes firebase-tools login
```

### 4. Build & unggah

```bash
fastlane android uat_distribute
```

Lane ini build APK release UAT lalu langsung mengunggahnya ke App Distribution
grup `testers`. Opsi:

```bash
fastlane android uat_distribute groups:internal notes:"UAT 27 Nov"
```

Hasil build tetap ada di `build/app/outputs/flutter-apk/app-uat-release.apk`
kalau perlu diunggah manual dulu (Console → App Distribution → *Distribute app*).

Penguji menerima email berisi tautan unduh dan diarahkan memasang **App Tester**.

### 5. Setelah terpasang

- Uninstall Qurafy UAT lama bila bundle ID-nya masih `uat.id.qurafy.app`.
- Uji Google Sign-In, FCM, notifikasi + suara adzan, audio latar, kunci fokus,
  dan pastikan Crashlytics menerima event dari build ini.
- Setiap versi baru harus menaikkan `version` di `pubspec.yaml` (`+N`).

---

## Prod — Play Console

App Distribution bisa dipakai untuk smoke test prod, tapi rilis ke pengguna
tetap lewat Play. Checklist lengkap ada di `docs/android-release-checklist.md`.

### 1. Prasyarat

- SHA release sudah terdaftar di app Android prod (`app.qurafy.quran`) — sudah.
- `.env.prod` masih menunjuk API UAT (lihat catatan di `.env.prod` dan
  checklist §1). Jangan rilis sebelum diganti ke `https://api.qurafy.my.id`.
- Naikkan `version` di `pubspec.yaml` sebelum build.

### 2. Build AAB

```bash
fastlane android prod
# hasil: build/app/outputs/bundle/prodRelease/app-prod-release.aab
```

### 3. Unggah ke Play

1. Play Console → buat app `app.qurafy.quran` (sekali saja, permanen).
2. Aktifkan **Play App Signing**.
3. Upload AAB ke **Internal testing** → tambah tester → kirim tautan.
4. Ambil SHA sertifikat Play: *App integrity* → *App signing key certificate*.
   Daftarkan SHA-1 + SHA-256 itu ke Firebase app Android prod, lalu unduh ulang
   `google-services.json` → `android/app/src/prod/`. Tanpa ini Google Sign-In
   mati pada build yang diunduh dari Play.
5. Setelah lolos internal, naik ke closed testing lalu production (bertahap).

### 4. Smoke test prod lewat App Distribution (opsional)

```bash
fastlane android prod_distribute
```

Build ini menulis analytics/crash ke project Firebase yang sama dengan UAT
(`qurafy-e9796`), jadi pisahkan lewat catatan rilis — bukan lewat project.

---

## Autentikasi di CI

Lane `*_distribute` memakai kredensial Firebase CLI dari mesin tempat lane
dijalankan. Untuk CI, set service account:

```bash
export GOOGLE_APPLICATION_CREDENTIALS=/path/ke-service-account.json
```

Service account butuh role **Firebase App Distribution Admin**. Jangan pakai
`firebase login` interaktif di runner.

Catatan: plugin `firebase_app_distribution` milik fastlane tidak dipakai karena
menuntut bundler, sedangkan fastlane di sini dari Homebrew. Lane memanggil
`npx firebase-tools` langsung — hasilnya sama, tanpa Gemfile.

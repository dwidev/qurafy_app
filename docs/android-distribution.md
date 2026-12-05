# Distribusi Android (UAT & Prod)

Build yang dibagikan selalu build **release** (R8 aktif), bukan debug.

## UAT — Firebase App Distribution

### 1. Prasyarat di Firebase Console

1. Project `qurafy-e9796` → **App Distribution** → _Get started_.
2. Tab **Testers & Groups** → buat grup `testers` → tambahkan email penguji.
3. App ID Android UAT: `1:399626238775:android:894babd4ff2d6317f138b2`
   (juga ada di `android/app/src/uat/google-services.json`).

### 2. Daftarkan SHA-1 build release

Build release UAT ditandatangani upload keystore UAT (`~/.keys/qurafy-uat.jks`,
alias `qurafy-uat`), terpisah dari key prod. Tanpa langkah ini Google Sign-In di
build UAT gagal dengan `ApiException: 10`.

Project settings → Your apps → Android `uat.app.qurafy.quran` → **Add fingerprint**:

```
SHA-1:   AE:22:08:60:4B:4B:DF:10:A0:70:4B:1B:3E:12:6A:45:D9:3F:BD:A5
SHA-256: 31:44:6B:B5:C9:8E:4D:21:AA:7F:FA:03:DF:D2:CF:B2:A2:11:38:9A:D9:2A:59:94:32:FE:97:7B:5A:12:47:28
```

Lalu unduh ulang `google-services.json` → `android/app/src/uat/`.

### 3. Login sekali per mesin

Plugin memakai kredensial cache Firebase CLI kalau tidak ada service account:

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
kalau perlu diunggah manual dulu (Console → App Distribution → _Distribute app_).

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
- `.env.prod` menunjuk `https://api.qurafy.site`. Jangan rilis sebelum API
  prod (DNS + HTTPS + deploy) hidup.
- Naikkan `version` di `pubspec.yaml` sebelum build.

### 2. Build AAB

Rilis resmi dibangun dari tag di CI (`android-prod-release.yml`), bukan dari laptop.
Lane fastlane hanya untuk build lokal saat uji:

```bash
fastlane android prod
# hasil: build/app/outputs/bundle/prodRelease/app-prod-release.aab
```

### 3. Unggah ke Play — manual oleh CEO

CI hanya menghasilkan artifact. Tidak ada unggah otomatis, tidak ada Play API.

**Ambil artifact**

1. Buka GitHub → **Actions** → **Android Prod — build AAB** → pilih run dari tag
   yang dimaksud (baris paling atas, nama run = tag).
2. Di bagian **Artifacts**, unduh `qurafy-prod-v<versi>`. Isinya:

   | File | Untuk apa |
   | --- | --- |
   | `app-prod-release.aab` | yang diunggah ke Play |
   | `app-prod-release.aab.sha256` | memastikan file tidak rusak saat diunduh |
   | `buildinfo.txt` | versi, tag, commit, waktu build UTC, tautan run |
   | `build/symbols/prod/` | membaca stack trace Crashlytics versi ini |

**Verifikasi sebelum unggah**

```bash
shasum -a 256 -c app-prod-release.aab.sha256   # macOS
sha256sum -c app-prod-release.aab.sha256       # Linux
cat buildinfo.txt                              # versi & tag harus sama dengan yang mau dirilis
```

Kalau checksum gagal, jangan unggah — unduh ulang artifact-nya.

**Unggah**

1. Play Console → buat app `app.qurafy.quran` (sekali saja, permanen).
2. Aktifkan **Play App Signing**.
3. **Internal testing** → **Create new release** → unggah `app-prod-release.aab`
   → tambah tester → kirim tautan.
4. Ambil SHA sertifikat Play: _App integrity_ → _App signing key certificate_.
   Daftarkan SHA-1 + SHA-256 itu ke Firebase app Android prod, lalu unduh ulang
   `google-services.json` → `android/app/src/prod/`. Tanpa ini Google Sign-In
   mati pada build yang diunduh dari Play. SHA ini baru ada setelah unggahan
   pertama, jadi butuh build berikutnya (`+N` naik) untuk build yang benar-benar
   bisa login lewat Play.
5. Setelah lolos internal, naik ke closed testing lalu production (bertahap).

Dua kesalahan yang paling sering terjadi saat rilis pertama:

- **AAB tidak bisa dipasang langsung di perangkat.** Untuk uji di perangkat,
  pakai APK UAT (bagian UAT di dokumen ini) atau pasang lewat tautan Internal
  testing.
- **Build dari Play memakai sertifikat Play App Signing, bukan keystore upload.**
  SHA-1/SHA-256 yang dipakai Google Sign-In di build Play berbeda dengan SHA
  keystore `~/.keys/qurafy-release.jks`. Yang wajib didaftarkan ke Firebase
  adalah SHA dari _App integrity → App signing key certificate_, bukan SHA
  keystore upload. Mendaftarkan SHA yang salah membuat login Google gagal
  (`ApiException: 10`) walau aplikasi berhasil diunggah.

### 4. Smoke test prod lewat App Distribution (opsional)

```bash
fastlane android prod_distribute
```

Build ini menulis analytics/crash ke project Firebase yang sama dengan UAT
(`qurafy-e9796`), jadi pisahkan lewat catatan rilis — bukan lewat project.

---

## Autentikasi di CI

Urutan autentikasi plugin: `service_credentials_file` → `firebase_cli_token` →
`FIREBASE_TOKEN` → cache `firebase login` → Application Default Credentials.

Untuk CI, pakai service account:

```bash
export GOOGLE_APPLICATION_CREDENTIALS=/path/ke-service-account.json
fastlane android uat_distribute
```

Service account butuh role **Firebase App Distribution Admin**. Jangan pakai
`firebase login` interaktif di runner.

---

## GitHub Actions

Workflow `.github/workflows/android-uat.yml` build APK release UAT lalu
mengunggahnya ke App Distribution grup `testers`. Sejak 4 Des 2026 auto-run saat
merge ke `development` dimatikan (build Gradle gagal dengan `Already watching
path: .../android`, exit 143), jadi sekarang **manual** lewat **Actions → Android
UAT → Run workflow** (bisa ganti grup dan tambah catatan rilis).

Catatan rilis diambil dari deskripsi PR, ditutup dengan hash commit yang
di-build.

Isi **Settings → Secrets and variables → Actions**:

| Secret | Isi |
| --- | --- |
| `UAT_ENV_FILE` | Seluruh isi `.env.uat` |
| `UAT_GOOGLE_SERVICES_JSON` | Isi `android/app/src/uat/google-services.json` |
| `ANDROID_KEYSTORE_BASE64` | `base64 -i ~/.keys/qurafy-uat.jks` (satu baris) |
| `ANDROID_KEYSTORE_PASSWORD` | `storePassword` dari `android/key.uat.properties` |
| `ANDROID_KEY_ALIAS` | `keyAlias` dari `android/key.uat.properties` (`qurafy-uat`) |
| `ANDROID_KEY_PASSWORD` | `keyPassword` dari `android/key.uat.properties` |
| `FIREBASE_SERVICE_ACCOUNT` | JSON service account role **Firebase App Distribution Admin** |

APK dan `build/symbols/uat` disimpan sebagai artifact 14 hari untuk membaca
stack trace Crashlytics.

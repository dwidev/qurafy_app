# Panduan Setup Google Sign-In & Firebase Auth (Android & iOS)

Panduan langkah demi langkah untuk mengonfigurasi Firebase Console, Android debug keystore (SHA-1), iOS URL Schemes, dan verifikasi alur sign-in pada aplikasi Qurafy dengan pemisahan Environment (UAT & PROD).

---

## 1. Identitas Aplikasi & Package Name Per Environment

| Environment           | Android Package Name (`applicationId`) | iOS Bundle Identifier  | Display Name |
| --------------------- | -------------------------------------- | ---------------------- | ------------ |
| **UAT (Staging)**     | `uat.app.qurafy.quran`                 | `uat.app.qurafy.quran` | `Qurafy UAT` |
| **PROD (Production)** | `app.qurafy.quran`                     | `app.qurafy.quran`     | `Qurafy`     |

---

## 2. Konfigurasi Firebase Console

1. Buka [Firebase Console](https://console.firebase.google.com/).
2. Buat project baru (contoh: `qurafy-uat` untuk UAT dan `qurafy-prod` untuk PROD).
3. Masuk ke menu **Build -> Authentication -> Get Started**.
4. Di tab **Sign-in method**, pilih provider **Google**:
   - Aktifkan toggle **Enable**.
   - Isi **Project public-facing name** (contoh: `Qurafy UAT`).
   - Pilih **Project support email**.
   - Simpan (**Save**).

---

## 3. Setup Platform Android (Environment UAT)

### 3.1 Mengambil SHA-1 Debug Keystore

Google Sign-In pada Android membutuhkan pendaftaran fingerprint SHA-1. Jalankan perintah berikut di terminal:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

Salin nilai pada baris **SHA1** (contoh: `A1:B2:C3:D4:...`).

### 3.2 Daftarkan Aplikasi Android UAT di Firebase

1. Di Firebase Console, buka **Project Settings** (ikon gear) -> tab **General**.
2. Di bagian **Your apps**, klik **Add app** -> pilih ikon **Android**.
3. Isi data:
   - **Android package name**: `uat.app.qurafy.quran` (untuk UAT) atau `app.qurafy.quran` (untuk PROD).
   - **App nickname**: `Qurafy Android UAT`.
   - **Debug signing certificate SHA-1**: Tempel nilai SHA-1 yang diambil pada langkah 3.1.
4. Klik **Register app**.
5. Unduh file `google-services.json`.

### 3.3 Penempatan File `google-services.json`

Pindahkan file yang diunduh ke direktori:

- UAT: `android/app/src/uat/google-services.json` atau `android/app/google-services.json`
- PROD: `android/app/src/prod/google-services.json`

Tanpa berkas PROD, build flavor `prod` gagal di task
`processProdDebugGoogleServices` (`File google-services.json is missing`).
Karena itu debug di emulator memakai flavor UAT:

```bash
flutter run --flavor uat --dart-define-from-file=.env.uat
```

Konfigurasi Android Studio dan VS Code di repo ini sudah memakai flavor UAT
sebagai bawaan.

---

## 4. Setup Platform iOS (Environment UAT)

### 4.1 Daftarkan Aplikasi iOS UAT di Firebase

1. Di Firebase Console -> **Project Settings** -> tab **General**.
2. Di bagian **Your apps**, klik **Add app** -> pilih ikon **iOS**.
3. Isi data:
   - **Apple bundle ID**: `uat.app.qurafy.quran` (untuk UAT) atau `app.qurafy.quran` (untuk PROD).
   - **App nickname**: `Qurafy iOS UAT`.
4. Klik **Register app**.
5. Unduh file `GoogleService-Info.plist`.

### 4.2 Penempatan File `GoogleService-Info.plist`

Pindahkan file ke direktori:

```
ios/Runner/GoogleService-Info.plist
```

### 4.3 Konfigurasi URL Schemes di `ios/Runner/Info.plist`

Buka file `ios/Runner/GoogleService-Info.plist` untuk melihat nilai `<key>REVERSED_CLIENT_ID</key>`.

Buka file `ios/Runner/Info.plist` dan tambahkan blok `CFBundleURLTypes` sebelum tag penutup `</dict>`:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <!-- Ganti dengan nilai REVERSED_CLIENT_ID dari GoogleService-Info.plist -->
            <string>com.googleusercontent.apps.1234567890-abcdefg</string>
        </array>
    </dict>
</array>
```

---

## 5. Menjalankan Smoke Test

### 5.1 Menjalankan Aplikasi Flavor UAT

```bash
flutter run --flavor uat --dart-define=ENV=uat
```

### 5.2 Alur Otentikasi

1. Buka halaman **LoginPage**.
2. Klik tombol **Lanjutkan dengan Google**.
3. Pilih akun Google.
4. Token Firebase `idToken` dikirim ke backend `POST https://api-uat.qurafy.site/api/v1/auth/google`.
5. Backend mengembalikan response `200 OK` (token Qurafy & user profile).
6. Navigasi otomatis ke `/home/dashboard`.

---

## 6. Troubleshooting Masalah Umum

| Masalah / Error                 | Penyebab                                                                            | Solusi                                                                                  |
| ------------------------------- | ----------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `ApiException: 10` (Android)    | Package name di Firebase bukan `uat.app.qurafy.quran` atau SHA-1 belum ditambahkan. | Daftarkan package `uat.app.qurafy.quran` dengan SHA-1 debug keystore.                   |
| `401 Unauthorized` dari Backend | Firebase project di backend Go berbeda dengan client mobile.                        | Pastikan backend UAT dan `google-services.json` mengarah ke Firebase project yang sama. |

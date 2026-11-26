# Panduan Lengkap Setup Flavors (UAT & PROD) di Xcode iOS

Dokumentasi ini menjelaskan secara rinci bagaimana arsitektur flavor di iOS bekerja, bagaimana Xcode Scheme terhubung ke file konfigurasi Firebase, dan panduan visual langkah demi langkah untuk menjalankannya langsung dari Xcode maupun Terminal.

---

## 1. Konsep Dasar & Alur Kerja

### Kenapa Butuh Setup Ini di iOS?
1. **Pemisahan Identitas Aplikasi**:
   - **UAT**: Bundle ID `uat.app.qurafy.quran`, Nama App: `Qurafy UAT`, Firebase Project: UAT.
   - **PROD**: Bundle ID `app.qurafy.quran`, Nama App: `Qurafy`, Firebase Project: Production.
2. **Keterbatasan Firebase iOS**:
   Firebase SDK di iOS **hanya bisa membaca satu file** bernama `GoogleService-Info.plist` di root aplikasi saat runtime.
3. **Solusi Otomatis**:
   Kita menyimpan master plist di dua folder terpisah (`ios/Firebase/uat/` dan `ios/Firebase/prod/`), lalu Xcode akan **otomatis menyalin file yang sesuai** setiap kali Anda memilih Scheme `uat` atau `prod`.

```
                  ┌──────────────┐
                  │ Pilih Scheme │
                  │  (UAT/PROD)  │
                  └──────┬───────┘
                         │
             ┌───────────┴───────────┐
             ▼                       ▼
    [ Scheme: UAT ]         [ Scheme: PROD ]
           │                       │
           ▼                       ▼
  Build Config: Debug-uat   Build Config: Debug-prod
           │                       │
           └───────────┬───────────┘
                       │
                       ▼
            [ copy_firebase_config.sh ]
       Mengecek nama build configuration:
       - Ada kata "uat"  -> Copy dari ios/Firebase/uat/
       - Ada kata "prod" -> Copy dari ios/Firebase/prod/
                       │
                       ▼
         [ Target: GoogleService-Info.plist ]
               (Dibaca Firebase SDK)
```

---

## 2. Struktur File & Folder yang Sudah Disiapkan

Di dalam folder `ios/`, struktur berikut sudah dibuat:

```
ios/
├── Firebase/
│   ├── uat/
│   │   └── GoogleService-Info.plist  <-- Taruh file Firebase UAT di sini
│   └── prod/
│       └── GoogleService-Info.plist  <-- Taruh file Firebase PROD di sini
│
├── Flutter/
│   ├── Debug-uat.xcconfig            <-- Bundle ID: uat.app.qurafy.quran, Name: Qurafy UAT
│   ├── Release-uat.xcconfig
│   ├── Profile-uat.xcconfig
│   ├── Debug-prod.xcconfig           <-- Bundle ID: app.qurafy.quran, Name: Qurafy
│   ├── Release-prod.xcconfig
│   └── Profile-prod.xcconfig
│
└── copy_firebase_config.sh           <-- Script otomatisasi copy plist
```

---

## 3. Langkah Setup di Xcode (Hanya Perlu Dilakukan Sekali)

Buka project iOS di Xcode:
```bash
open ios/Runner.xcodeproj
```

---

### Langkah A: Tambahkan Build Configurations di Xcode

1. Di panel kiri Xcode (Project Navigator), klik icon biru paling atas: **Runner**.
2. Di panel tengah, di bawah menu **PROJECT**, pilih **Runner**.
3. Buka tab **Info**.
4. Di bagian **Configurations**, klik tombol `+` di bawah daftar konfigurasi:
   - Pilih **Duplicate "Debug" Configuration** -> beri nama: `Debug-uat`
   - Pilih **Duplicate "Debug" Configuration** -> beri nama: `Debug-prod`
   - Pilih **Duplicate "Release" Configuration** -> beri nama: `Release-uat`
   - Pilih **Duplicate "Release" Configuration** -> beri nama: `Release-prod`
   - Pilih **Duplicate "Profile" Configuration** -> beri nama: `Profile-uat`
   - Pilih **Duplicate "Profile" Configuration** -> beri nama: `Profile-prod`
5. Buka dropdown konfigurasi yang baru dibuat, pastikan file konfigurasi `.xcconfig` di bawah folder `Flutter/` terpilih sesuai namanya (contoh: `Debug-uat` memilih `Debug-uat.xcconfig`).

---

### Langkah B: Daftarkan Script di Build Phases

Agar Xcode menjalankan `copy_firebase_config.sh` secara otomatis saat tombol **Run (Cmd + R)** ditekan:

1. Di panel tengah Xcode, di bawah menu **TARGETS**, pilih **Runner**.
2. Buka tab **Build Phases**.
3. Klik tombol `+` di kiri atas tab -> pilih **New Run Script Phase**.
4. Beri nama (klik dua kali pada teks "Run Script"): `Copy Firebase Config By Flavor`.
5. Di kotak teks hitam di bawah shell `/bin/sh`, masukkan perintah berikut:
   ```bash
   "${SRCROOT}/copy_firebase_config.sh"
   ```
6. Tarik/Drag posisi baris `Copy Firebase Config By Flavor` ke atas, tempatkan **sebelum "Compile Sources"**.

---

### Langkah C: Membuat Scheme `uat` dan `prod` di Xcode

1. Di menu bar paling atas Xcode, klik **Product -> Scheme -> Manage Schemes...**
2. Klik tombol `+` di pojok kiri bawah pop-up:
   - **Target**: `Runner`
   - **Name**: `uat`
   - Klik **OK**.
3. Pilih scheme **uat** yang baru muncul, lalu klik tombol **Edit...** (di pojok kiri bawah pop-up):
   - Di tab **Run** (kolom kiri): ubah *Build Configuration* menjadi **`Debug-uat`**.
   - Di tab **Test**: ubah *Build Configuration* menjadi **`Debug-uat`**.
   - Di tab **Profile**: ubah *Build Configuration* menjadi **`Profile-uat`**.
   - Di tab **Analyze**: ubah *Build Configuration* menjadi **`Debug-uat`**.
   - Di tab **Archive**: ubah *Build Configuration* menjadi **`Release-uat`**.
   - Klik **Close**.
4. Ulangi langkah 2 & 3 untuk membuat scheme **`prod`**:
   - Buat scheme bernama `prod`.
   - Ubah tab **Run** -> `Debug-prod`, **Profile** -> `Profile-prod`, **Archive** -> `Release-prod`.

---

## 4. Cara Menjalankan Aplikasi

### Opsi 1: Menjalankan dari Xcode GUI
1. Di toolbar bagian atas Xcode (di sebelah tombol Play / Stop dan nama simulator):
   - Klik dropdown Scheme -> pilih **`uat`** atau **`prod`**.
   - Pilih target device / simulator (misal: iPhone 16 Pro).
2. Tekan tombol **Play** (atau shortcut **`Cmd + R`**).
3. Xcode akan otomatis menjalankan script, menyalin file plist yang tepat, mengompilasi, dan membuka aplikasi.

---

### Opsi 2: Menjalankan dari Terminal / VS Code
Anda juga bisa menjalankannya lewat Flutter CLI biasa:

- **Environment UAT**:
  ```bash
  flutter run --flavor uat --dart-define=ENV=uat
  ```

- **Environment PROD**:
  ```bash
  flutter run --flavor prod --dart-define=ENV=prod
  ```

---

## 5. Ringkasan Tanya Jawab (FAQ)

### Q: Mengapa saat saya ganti scheme di Xcode, script otomatis tahu file mana yang harus diambil?
**A:** Saat Anda memilih scheme `uat`, Xcode mengeset environment variable internal `${CONFIGURATION}` bernilai `Debug-uat`. Script `copy_firebase_config.sh` memeriksa variabel ini:
```bash
if echo "$CONFIGURATION" | grep -iq "uat"; then
    FLAVOR="uat"
else
    FLAVOR="prod"
fi
```
Karena mendeteksi kata `"uat"`, script langsung menyalin file dari `ios/Firebase/uat/GoogleService-Info.plist` ke target build aplikasi Anda.

### Q: Apa yang terjadi jika file `ios/Firebase/uat/GoogleService-Info.plist` belum saya taruh?
**A:** Script akan menampilkan peringatan di log Xcode:
`Warning: .../ios/Firebase/uat/GoogleService-Info.plist not found. Fallback to Runner/GoogleService-Info.plist if exists.`
Pastikan Anda sudah meletakkan file plist dari Firebase Console di dalam folder tersebut sebelum menjalankan aplikasi.

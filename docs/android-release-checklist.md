# Checklist Rilis Android — Qurafy

Urutan pengerjaan: **Blocker → Build → Firebase/Google → Play Console → Rollout**.
Jangan lompat ke Play Console sebelum semua blocker §1 selesai.

Status konfigurasi per 27 Nov 2026 (perlu dicek ulang sebelum rilis):

| Area                        | Kondisi sekarang                                                                                                                                                   | Status       |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------ |
| Signing release             | `android/key.properties` → `~/.keys/qurafy-release.jks` (alias `qurafy`, SHA-1 `94:60:56:…`, valid s/d 2054); task release digagalkan kalau file itu tidak lengkap | ✅           |
| `google-services.json` prod | ada di `android/app/src/prod/`, package `app.qurafy.quran`, SHA-1 release terdaftar (`oauth_client` type 1)                                                        | ✅           |
| Flavor                      | `uat` (`uat.app.qurafy.quran`) + `prod` (`app.qurafy.quran`)                                                                                                       | ✅           |
| Environment                 | `--dart-define-from-file=.env.prod`; `BASE_URL=https://api.qurafy.site`                                                                                            | ✅           |
| Project Firebase            | prod & UAT memakai project yang sama (`qurafy-e9796`), Crashlytics/Analytics bercampur                                                                             | ⚠️ keputusan |
| Ikon adaptive               | `mipmap-anydpi-v26/` + lapisan foreground/monochrome                                                                                                               | ✅           |
| Ikon notifikasi             | `drawable-*/ic_notification` (siluet putih)                                                                                                                        | ✅           |
| R8/minify                   | `isMinifyEnabled` + `isShrinkResources` aktif; keep rules di `android/app/proguard-rules.pro`, resource lewat `res/raw/keep.xml`                                   | ✅           |

---

## 1. Blocker (wajib sebelum build release)

- [x] **Buat keystore release** (sekali saja, simpan di password manager + backup offline):
      `bash
  keytool -genkeypair -v -keystore ~/.keys/qurafy-release.jks \
    -keyalg RSA -keysize 2048 -validity 10000 -alias qurafy
  `
      Keystore hilang = aplikasi tidak bisa di-update lagi. Ini risiko terbesar di seluruh checklist.
      Sudah ada: `~/.keys/qurafy-release.jks`, alias `qurafy`, valid s/d 14 Apr 2054.
- [x] Buat `android/key.properties` (sudah masuk `.gitignore`, jangan pernah commit):
      `properties
  storePassword=...
  keyPassword=...
  keyAlias=qurafy
  storeFile=/Users/<user>/.keys/qurafy-release.jks
  `
- [x] Ubah `android/app/build.gradle.kts`: - load `key.properties` → `signingConfigs.create("release")` - `buildTypes.release.signingConfig = signingConfigs.getByName("release")` - release digagalkan bila `key.properties` tidak ada/tidak lengkap - (opsional) `isMinifyEnabled = true`, `isShrinkResources = true` + `proguard-rules.pro` — **sudah**
- [x] Taruh **`google-services.json` project PROD** di `android/app/src/prod/google-services.json`.
      Tanpa ini build `prod` gagal (plugin google-services), dan kalau salah taruh, prod akan menulis analytics/crash ke project Firebase UAT.
      Sudah ada: package `app.qurafy.quran`, SHA-1 release terdaftar.
- [ ] Cek `applicationId` build yang keluar: `uat.app.qurafy.quran` vs `app.qurafy.quran`.
- [ ] Pastikan `targetSdk` (`flutter.targetSdkVersion`) memenuhi syarat minimum Google Play terbaru — https://developer.android.com/google/play/requirements/target-sdk
- [ ] Konfirmasi backend prod (`BASE_URL` di `.env.prod`) hidup, HTTPS valid, dan CORS/domain tidak mengarah ke server UAT.
      `.env.prod` memakai `https://api.qurafy.site`. Jangan rilis ke Play sebelum DNS, HTTPS, dan deploy API prod hidup.
- [ ] Cek `APP_KEY` / `APP_SECRET` di `.env.prod` bukan nilai dev (`qurafy_client_dev` / `secret`).

---

## 2. Build & uji release

- [ ] Naikkan versi di `pubspec.yaml` (`version: X.Y.Z+N`) — `N` harus selalu naik.
- [ ] Format & analisa bersih:
      `bash
  dart format lib test
  flutter analyze
  flutter test
  `
- [ ] Secrets repo untuk build prod sudah diisi (Settings → Secrets and variables → Actions): `PROD_ENV_FILE`, `PROD_GOOGLE_SERVICES_JSON`, `PROD_KEYSTORE_BASE64`, `PROD_KEYSTORE_PASSWORD`, `PROD_KEY_ALIAS`, `PROD_KEY_PASSWORD`. Tanpa ini workflow tag gagal di langkah build.
- [ ] Build bundle produksi — **dari tag**, bukan dari laptop. Tag `v<versi>` di commit `release/x.y.z` yang sudah lolos gate di atas memicu `.github/workflows/android-prod-release.yml`, yang menjalankan `tool/check_version.sh` dan build AAB dengan secrets prod. Unduh artifact AAB + `build/symbols/` dari run tersebut. Build manual hanya untuk uji lokal:
      `bash
  flutter build appbundle --flavor prod \
    --dart-define-from-file=.env.prod \
    --obfuscate --split-debug-info=build/symbols
  `
      Simpan folder `build/symbols/` per versi — tanpa itu stack trace Crashlytics tidak terbaca.
- [ ] Build APK release untuk uji lokal (opsional, `--split-per-abi` bila perlu).
- [ ] Smoke test di **perangkat fisik** dengan build release (bukan debug): - login Google (release SHA — lihat §3) - baca Quran, pindah surat, audio murottal latar + kontrol notifikasi - Khatam plan: buat, tandai selesai, regenerate - notifikasi waktu sholat (termasuk setelah reboot) & pengingat - mode hafalan (rekam mikrofon + izin) - kunci aplikasi / fokus (overlay + Jangan Ganggu) - pembelian/entitlement Pro - share kartu ke galeri - mode gelap, font scale besar, layar kecil
- [ ] Uji upgrade dari versi Play sebelumnya (data lokal & sesi login tidak hilang).
- [ ] Cek crash startup di perangkat API rendah (minSdk 24) — desugaring `java.time` dipakai notifikasi lokal.

---

## 3. Firebase & Google

- [x] Daftarkan **SHA-1 dan SHA-256 keystore release** di Firebase project prod (Project Settings → Your apps → Android `app.qurafy.quran`). Unduh ulang `google-services.json`.
      Sudah: `oauth_client` type 1 dengan `certificate_hash 9460564f…` (SHA-1 `94:60:56:…`).
- [ ] Kalau memakai **Play App Signing**, daftarkan juga SHA dari sertifikat Play (App integrity → App signing key certificate). Kalau tidak, Google Sign-In mati setelah upload ke Play.
- [ ] Verifikasi Crashlytics menerima crash dari build prod (paksa 1 crash di internal track, cek console).
- [ ] Verifikasi FCM prod mengirim ke build prod (bukan token UAT).
- [ ] Aktifkan alert Crashlytics (velocity alert / regressed issue) ke email tim.
- [ ] Cek `GoogleService-Info`/konfigurasi lain tidak menunjuk project UAT.

---

## 4. Play Console

Semua langkah di bagian ini dikerjakan **manual oleh CEO**. CI hanya menghasilkan
AAB di artifact (beserta `sha256` dan `buildinfo.txt`); tidak ada upload otomatis,
tidak ada Play API, dan tidak ada CD.

**Kebijakan & deklarasi**

- [ ] **Data safety form**: data dikumpulkan = lokasi (waktu sholat), audio (mode hafalan), info akun Google, riwayat bacaan, analytics/crash. Nyatakan apakah dienkripsi saat transit, bisa dihapus, dibagikan ke pihak ketiga.
- [ ] **Izin sensitif** — siapkan justifikasi tertulis: - `RECORD_AUDIO` → butuh _prominent disclosure_ in-app sebelum minta izin. - `ACCESS_FINE_LOCATION` → hanya untuk waktu sholat, jelaskan di deskripsi & privasi. - `SYSTEM_ALERT_WINDOW` (kunci aplikasi) → Play meninjau khusus; siapkan alasan + video demo bila diminta. - `FOREGROUND_SERVICE_SPECIAL_USE` (kunci fokus, live activity) → deklarasikan tipe FGS di Console beserta deskripsi subtype. - `SCHEDULE_EXACT_ALARM` → pastikan ada fallback inexact (sudah ada), jelaskan di form. - `ACCESS_NOTIFICATION_POLICY` (Jangan Ganggu) → hanya diaktifkan manual user.
- [ ] **Kebijakan privasi** URL publik (`.env.prod` `WEB_BASE_URL` harus menyajikan halaman ini).
- [ ] **URL hapus akun** (wajib karena ada pembuatan akun Google Sign-In) — halaman web + jalur in-app.
- [ ] Content rating questionnaire.
- [ ] Target audience & "app for children" = bukan.
- [ ] Kategori aplikasi + tag (Religion/Education).

**Listing**

- [ ] Nama `Qurafy`, deskripsi singkat (80 char) & panjang (4000 char).
- [ ] Ikon 512×512, feature graphic 1024×500, minimal 4 screenshot ponsel.
- [ ] Email kontak developer + situs web.
- [ ] Catatan rilis (release notes) versi ini.

**Distribusi**

- [ ] Buat app di Play Console dengan `app.qurafy.quran` (sekali saja, applicationId permanen).
- [ ] Aktifkan Play App Signing.
- [ ] Upload AAB ke **internal testing** → uji via link → naik ke **closed testing** (min. 12 tester / 14 hari jika akun developer baru).
- [ ] Isi _Countries/regions_.
- [ ] Siapkan jalur UAT terpisah sebagai build `uat` (bisa lewat Firebase App Distribution, tidak perlu Play).

---

## 5. Rollout & pasca-rilis

- [ ] Rollout bertahap (10% → 50% → 100%), pantau Crashlytics + ANR + Play vitals setiap tahap.
- [ ] Siapkan rencana rollback: **tidak bisa menurunkan versionCode** di Play, jadi perbaikan harus versi baru. Jeda rollout bila crash-free < target.
- [ ] Pastikan backend kompatibel dengan versi lama (user yang belum update).
- [ ] Arsipkan artefak: AAB, `build/symbols/`, commit hash, isi `.env.prod` (tanpa secret), dan catatan versi.
- [ ] Tag git rilis: `git tag v<pubspec version>` (mis. `v1.0.0+1`). Nama tag harus persis `v<versi>`: workflow prod hanya trigger di `v*` dan `tool/check_version.sh` menolak tag yang tidak cocok. Push tag hanya setelah konfirmasi eksplisit (AGENTS.md §7), karena push tag langsung memulai build prod.

---

## 6. Perintah ringkas

```bash
# UAT (internal) lewat fastlane → Firebase App Distribution
fastlane android uat_distribute

# PROD (Play): satu-satunya jalur rilis resmi
git tag v<versi>          # commit harus ada di release/x.y.z (atau development)
git push origin v<versi>  # memicu build AAB prod di CI; hanya setelah konfirmasi
# atau Actions → Android Prod — build AAB → Run workflow
```

---

## 7. Item yang sengaja belum dicakup

- Play Billing / subscription (belum ada di dependensi; perlu dokumen terpisah).
- CI/CD upload otomatis ke Play (fastlane / gradle-play-publisher) — upload pertama dan seterusnya masih manual, dan Play API tidak bisa membuat app baru.
- Pelacakan iOS — dokumen terpisah.

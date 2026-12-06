# Release Playbook — Android

Urutan dari "batch rilis dimulai" sampai "ada di store dan `main` mencerminkannya".
**Nashr**: CI, tag, branch. **CEO**: Play Console, keputusan tag, keputusan rilis.

## 0. Prasyarat sekali saja

- [ ] App `app.qurafy.quran` ada di Play Console, **Play App Signing** aktif.
- [ ] Secrets CI: `PROD_ENV_FILE`, `PROD_GOOGLE_SERVICES_JSON`, `PROD_KEYSTORE_BASE64`,
      `PROD_KEYSTORE_PASSWORD`, `PROD_KEY_ALIAS`, `PROD_KEY_PASSWORD`.
- [ ] `main` = isi store 100% terakhir — **kecuali siklus pertama**. Untuk rilis
      pertama, `main` belum pernah masuk store, jadi prasyarat ini tidak berlaku:
      mulai dari `1.0.0+1`, dan `main` baru menjadi cermin store setelah rilis
      pertama mencapai production 100%.

## 1. Buka siklus rilis

```bash
git checkout main && git pull
git checkout -b release/v1.0.0
```

- [ ] Set `version: 1.0.0+N` di `release/v1.0.0` (N lebih tinggi dari store).
- [ ] Buka Play Console → app → versi tertinggi yang sudah diunggah, catat
      versionCode-nya, lalu pastikan `+N` di pubspec lebih besar. Tidak ada alat
      yang memeriksa ini otomatis: repo tidak memakai Play API.
- [ ] Push branch, lalu beri tahu semua pekerja: **base PR harus `release/v1.0.0`**.
- [ ] Tambahkan entri `CHANGELOG.md` (boleh bertahap, dilengkapi sebelum tag).

## 2. Kerjakan fitur di dalam siklus

- [ ] `feat/*`, `enh/*`, `fix/*` dicabang dari `release/v1.0.0`.
- [ ] PR balik ke `release/v1.0.0`. App CI wajib hijau (analyze + test).
- [ ] Jangan merge ke `main`. Guard akan menolaknya.

## 3. Keputusan rilis

- [ ] CEO memutuskan kapan tag dibuat (fitur yang belum siap tetap di branch-nya).
- [ ] `CHANGELOG.md` lengkap untuk versi ini.
- [ ] `./tool/check_version.sh` lulus di release branch.
- [ ] Cek ulang versionCode tertinggi di Play Console; `+N` harus lebih besar.
      Kalau terlewat, unggahan AAB ditolak dan pesannya menyebut versionCode yang
      diharapkan. Jangan menaikkan `+N` setelah kegagalan itu tanpa memperbarui
      pubspec dan tag.
- [ ] Tidak ada PR terbuka yang masih wajib masuk.

## 4. Tag dan build

```bash
git checkout release/v1.0.0 && git pull
git tag -a v1.0.0+N -m "Rilis 1.0.0+N"
git push origin v1.0.0+N
```

- [ ] Workflow **Android Prod — build AAB** berjalan (~18–20 menit, build saja).
- [ ] Unduh artifact `qurafy-prod-v1.0.0+N`.

## 5. Verifikasi artifact

```bash
shasum -a 256 -c app-prod-release.aab.sha256
cat buildinfo.txt
```

- [ ] Checksum `OK`, `buildinfo.txt` cocok dengan versi dan tag.
- [ ] AAB tidak bisa dipasang di perangkat; uji lewat APK UAT atau tautan Internal testing.

## 6. Unggah (CEO)

- [ ] Play Console → **Internal testing** → **Create new release** → unggah AAB.
- [ ] Tambah tester, pasang dari Play, uji asap (login, baca, notifikasi).
- [ ] Ambil SHA dari **App integrity → App signing key certificate**.

## 7. Build kedua untuk Google Sign-In

Build dari Play ditandatangani ulang, jadi build pertama belum bisa login Google.

- [ ] Daftarkan SHA Play ke Firebase app Android prod, unduh ulang `google-services.json`.
- [ ] Naikkan `+N`, tag `v1.0.0+(N+1)`, build, unggah.
- [ ] Uji login Google pada build yang dipasang dari Play.

## 8. Rollout dan pemantauan

- [ ] Production bertahap: 5% → 20% → 100%.
- [ ] Pantau Crashlytics tiap tahap; hentikan bila crash-free rate turun.

## 9. Tutup siklus

```bash
git checkout main && git merge --ff-only release/v1.0.0 && git push
```

- [ ] Hanya setelah production **100%**.
- [ ] Hapus release branch (`git push origin --delete release/v1.0.0`).
- [ ] Siklus berikutnya dimulai dari `main` yang kini identik dengan store.

## 10. Hotfix

**Tidak ada siklus berjalan:** cut `release/x.y.z` dari `main`, naikkan PATCH, tag, rilis,
lalu ff `main` setelah 100%.

**Ada siklus berjalan:** bekukan siklus itu, cut hotfix dari `main`, rilis, lalu
**merge `main` ke release branch yang dibekukan**. Lupa langkah ini = hotfix hilang.

**Rollout baru sebagian (mis. 20%):** hentikan rollout, perbaiki **di release branch yang
sama**, naikkan `+N`, tag ulang, unggah, lanjutkan rollout.

## Rollback

Android tidak punya tombol kembali ke versi sebelumnya.

1. **Hentikan rollout** di Play Console agar versi bermasalah tidak menyebar.
2. Perbaiki lewat hotfix dengan build number lebih tinggi, unggah, lanjutkan.

Karena itu rollout bertahap wajib: rollback yang sebenarnya adalah "berhenti menyebar,
lalu kirim perbaikan".

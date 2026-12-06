# Release Playbook — Android

Urutan lengkap dari "kode siap" sampai "ada di Play". Setiap langkah punya pemilik:
**Nashr** (CI dan tag) atau **CEO** (Play Console dan keputusan rilis).

## 0. Prasyarat sekali saja

- [ ] App `app.qurafy.quran` dibuat di Play Console, **Play App Signing** aktif.
- [ ] Secrets CI terisi: `PROD_ENV_FILE`, `PROD_GOOGLE_SERVICES_JSON`,
      `PROD_KEYSTORE_BASE64`, `PROD_KEYSTORE_PASSWORD`, `PROD_KEY_ALIAS`,
      `PROD_KEY_PASSWORD`.
- [ ] `main` adalah default branch; `flutter analyze` dan `flutter test` hijau.

## 1. Tentukan isi rilis

- [ ] Daftar PR yang ikut rilis disepakati. Yang belum siap **tidak** di-merge.
- [ ] Tidak ada perubahan setengah jadi di `main`.

## 2. Potong release branch

```bash
git checkout main && git pull
git checkout -b release/1.0.0
git push origin release/1.0.0
```

- [ ] Beri tahu pemilik PR: base PR diubah ke `release/1.0.0`.
- [ ] Release branch hanya menerima `fix/*`.

## 3. Freeze: versi dan changelog

- [ ] `pubspec.yaml`: `version: 1.0.0+1` (build number harus naik dari versi store terakhir).
- [ ] `CHANGELOG.md`: isi bagian versi ini. Tidak boleh kosong.
- [ ] `./tool/check_version.sh` lulus.
- [ ] PR `chore/release-1.0.0` ke `release/1.0.0`, App CI hijau, merge.

## 4. Tag dan build

```bash
git checkout release/1.0.0 && git pull
git tag -a v1.0.0+1 -m "Rilis 1.0.0+1"
git push origin v1.0.0+1
```

- [ ] Workflow **Android Prod — build AAB** berjalan (20–30 menit).
- [ ] Kunjungi run: Actions → pilih run tag → Artifacts.
- [ ] Unduh `qurafy-prod-v1.0.0+1`.

## 5. Verifikasi artifact (sebelum unggah)

```bash
shasum -a 256 -c app-prod-release.aab.sha256   # macOS
cat buildinfo.txt                              # versi & tag harus sama dengan rilis
```

- [ ] Checksum `OK`.
- [ ] `buildinfo.txt` menyebut versi dan tag yang benar.
- [ ] Ukuran AAB wajar (contoh build saat ini ±104 MB).

**AAB tidak bisa dipasang langsung di perangkat.** Untuk uji di HP pakai APK UAT,
atau pasang lewat tautan Internal testing setelah diunggah.

## 6. Unggah ke Play (CEO)

- [ ] Play Console → app → **Internal testing** → **Create new release**.
- [ ] Unggah `app-prod-release.aab`.
- [ ] Tambah tester, kirim tautan, pasang dari Play.
- [ ] Salin SHA-1 + SHA-256 dari **App integrity → App signing key certificate**.
- [ ] Daftarkan SHA itu ke Firebase app Android prod, unduh ulang `google-services.json`,
      taruh di `android/app/src/prod/`.

## 7. Build kedua untuk Google Sign-In

Build pertama dari Play **belum** bisa login Google, karena ditandatangani ulang oleh Play.

- [ ] Naikkan build number: `1.0.0+2`.
- [ ] Tag `v1.0.0+2`, build, unduh, unggah.
- [ ] Uji login Google pada build yang dipasang dari Play.

## 8. Setelah upload dikonfirmasi

```bash
git checkout main && git merge --ff-only release/1.0.0 && git push
```

- [ ] `main` sudah sama dengan kode yang dirilis.
- [ ] Release branch dihapus (`git push origin --delete release/1.0.0`).

## 9. Rollout dan pemantauan

- [ ] Internal → closed testing → production bertahap (5% → 20% → 100%).
- [ ] Pantau Crashlytics dan crash-free rate tiap tahap.
- [ ] Hentikan rollout bila crash-free rate turun; perbaiki lewat hotfix.

## 10. Hotfix

```bash
git checkout -b release/1.0.1 v1.0.0+2   # dari tag yang ada di store
# perbaiki, naikkan PATCH + build number, isi changelog
git tag -a v1.0.1+3 -m "Hotfix 1.0.1+3" && git push origin v1.0.1+3
```

Setelah upload dikonfirmasi, fast-forward `main` ke `release/1.0.1`.

## Rollback

Android tidak punya tombol "kembalikan ke versi sebelumnya" di Play. Yang bisa dilakukan:

1. **Hentikan rollout** (Play Console → Release → Halt rollout) agar versi rusak tidak
   menyebar lebih jauh.
2. Perbaiki di hotfix dan unggah build baru dengan build number lebih tinggi.

Karena itu build number selalu naik dan rollout bertahap: rollback sebenarnya adalah
"berhenti menyebar lalu kirim perbaikan".

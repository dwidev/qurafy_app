# Branching — Qurafy app

Keputusan 6 Des 2026 (final): **satu release branch aktif**. Semua pekerjaan masuk ke
release branch itu, dan `main` baru menerima hasilnya setelah rilis diterima store.

| Branch | Isi |
| --- | --- |
| `main` | **Cermin store.** Hanya menerima fast-forward dari `release/x.y.z` setelah production 100%. Tidak menerima PR fitur. |
| `release/x.y.z` | Integrasi rilis yang sedang berjalan. Hidup selama siklus, dipotong dari `main`. |
| `feat/*`, `enh/*`, `fix/*` | Selalu dicabang dari `release/x.y.z` yang aktif, PR-nya kembali ke sana. |
| tag `vX.Y.Z+N` | Build yang diunggah. Dibuat di commit release branch. |

## Alur satu siklus

```
main (isi store 100%)
  │ 1. cut + set version
  ▼
release/v1.0.0 ── feat/a ──┐
               ── enh/b ──┤ 2. PR ke release, analyze+test per PR
               ── fix/c ──┘
  │ 3. tag v1.0.0+1 → bundle CI → upload → rollout
  │ 4. production 100%
  ▼
main (ff ke release/v1.0.0) → release branch dihapus → siklus berikutnya
```

## Aturan

1. **Satu release branch aktif.** Siklus berikutnya baru dimulai setelah yang sekarang
   masuk `main`.
2. **Kapan tag dibuat = keputusan CEO**, bukan otomatis saat pekerjaan selesai. Release
   branch boleh terbuka selama fitur masih masuk.
3. **Versi ditetapkan saat release branch dipotong** (`version: X.Y.Z+N` di release branch).
   `+N` harus lebih tinggi dari versi terakhir di store sejak awal siklus.
4. **PR selalu ke release branch**, bukan ke `main`. Default GitHub tetap `main`, jadi
   base PR harus diubah manual. PR ke `main` dari branch non-`release/*` ditolak workflow
   `guard-pr-to-main.yml`.
5. **`main` di-fast-forward setelah production rollout 100%**, bukan setelah upload.
6. Branch fitur/fix tidak pernah menyentuh `version:`.

## Hotfix

**Saat tidak ada siklus berjalan:** potong `release/x.y.z` dari `main`, naikkan PATCH,
perbaiki, tag, unggah, lalu ff `main` setelah 100%.

**Saat release branch lain sedang berjalan:** bekukan release itu, potong hotfix dari
`main`, rilis hotfix, lalu **merge `main` kembali ke release branch yang dibekukan**
sebelum tag berikutnya. Kalau langkah merge balik ini lupa, perbaikan hotfix hilang di
rilis besar.

**Saat rollout baru sebagian (mis. 20%):** hentikan rollout, perbaiki di release branch
yang sama, naikkan `+N`, tag ulang, unggah, lalu lanjutkan rollout. Tidak memotong branch
baru, karena versi yang sedang berjalan masih versi yang sama.

## Penegakan

Repo privat di plan free: branch protection dan ruleset tidak tersedia (403). Penggantinya:

- `guard-pr-to-main.yml` menolak PR ke `main` selain dari `release/*`.
- App CI wajib hijau untuk PR ke `main` dan `release/**`.
- Workflow prod menolak tag yang commit-nya bukan bagian dari `main` atau `release/*`.
- `tool/check_version.sh` menjaga tag sama dengan `version:` di pubspec.
- Build tag tidak menjalankan analyze/test; seluruh gate kualitas ada di PR.

# Branching — Qurafy app

Keputusan 6 Des 2026 (revisi): kode masuk ke **branch rilis dulu**, baru setelah build
diunggah ke store boleh masuk `development` dan `main`.

| Branch            | Isi                                                                   |
| ----------------- | --------------------------------------------------------------------- |
| `release/x.y.z`   | Integrasi rilis yang sedang berjalan. Semua fitur rilis masuk ke sini. |
| `development`     | Cermin kode yang **sudah** dirilis. Diperbarui hanya setelah upload store. |
| `feat/*`, `fix/*` | Dicabang dari `release/x.y.z` yang aktif.                             |
| `main`            | Cermin isi store. Hanya fast-forward dari tag rilis.                   |
| tag `vX.Y.Z+N`    | Titik rilis, dibuat di commit `release/x.y.z`.                         |

## Alur satu rilis

```
development (rilis lalu)
      │  cut
      ▼
release/1.1.0 ── feat/a, feat/b (PR ke release/1.1.0, CI wajib)
      │  freeze: naikkan version + changelog
      │  tag v1.1.0+3 → CI build AAB → CEO upload ke Play
      ▼  setelah terunggah & smoke test
development (ff ke release/1.1.0)      main (ff ke tag)
```

1. **Mulai siklus** — potong `release/x.y.z` dari `development`. Satu waktu hanya boleh ada
   satu release branch aktif.
2. **Kerja** — `feat/*` dan `fix/*` selalu dicabang dari `release/x.y.z`, PR-nya juga ke sana.
   Fitur yang belum siap tetap di branch-nya; merge ke release berarti ikut rilis ini.
3. **Freeze** — naikkan `version: X.Y.Z+N` dan isi `CHANGELOG.md` di release branch.
   Branch fitur tidak pernah menyentuh `version:` supaya tidak bentrok.
4. **Rilis** — tag `vX.Y.Z+N` di commit release branch, push tag. CI menjalankan analyze,
   test, lalu build AAB prod. CEO mengunduh artifact dan mengunggahnya ke Play.
5. **Setelah terunggah** — baru `development` dan `main` dinaikkan:
   ```bash
   git checkout development && git merge --ff-only release/x.y.z && git push
   git checkout main && git merge --ff-only vX.Y.Z+N && git push
   ```
6. Release branch boleh dihapus setelah langkah 5; siklus berikutnya memotong dari
   `development` yang kini sama dengan kode di store.

## Aturan

- `development` tidak menerima PR fitur. Isinya hanya hasil fast-forward dari release branch.
- `main` tidak menerima PR sama sekali; hanya fast-forward dari tag.
- Release branch hanya menerima PR `fix/*` setelah freeze, tidak menerima fitur baru.
- Freeze maksimal 2–3 hari.
- `+N` naik setiap build yang diunggah, termasuk build ulang dengan kode yang sama.

## Hotfix

Sama seperti rilis biasa, hanya lebih kecil: potong `release/x.y.z` dari `development`
(kode yang sedang di store), perbaiki, naikkan PATCH, tag, upload, lalu fast-forward
`development` dan `main`. Tidak ada jalur khusus.

## Kalau ada fitur yang harus dibatalkan setelah masuk release

Revert commit-nya di release branch, bukan di `development` (yang belum menerima apa pun).
Itu keuntungan alur ini: kode yang belum dirilis cukup dibuang di satu tempat.

## Penegakan

Repo privat di plan free, jadi branch protection dan ruleset tidak tersedia (403).

- `development` adalah default branch GitHub, jadi PR baru otomatis mengarah ke sana —
  **ubah base PR ke `release/x.y.z`** selama siklus rilis berjalan. Ini sumber kesalahan
  yang paling sering; periksa base sebelum membuka PR.
- `main` dan `development` hanya di-merge dengan `--ff-only`; kalau gagal, ada commit nyasar.
- App CI berjalan untuk PR ke `development` dan `release/**`.
- Workflow prod menolak tag yang commit-nya bukan bagian dari `development` atau
  `release/*`, sehingga build tidak bisa lahir dari branch acak.

# Branching — Qurafy app

Keputusan 5 Des 2026: `development` adalah satu-satunya branch yang isinya boleh dirilis.
Semua kerja dikerjakan di branch sendiri, dan baru masuk `development` saat sudah siap rilis.

| Branch            | Isi                                                                 |
| ----------------- | ------------------------------------------------------------------- |
| `development`     | Default branch. Hanya berisi kode yang siap dirilis.                |
| `feat/*`, `fix/*` | Selalu dicabang dari `development`. Merge hanya saat siap dirilis.   |
| `main`            | Cermin isi store. Hanya fast-forward dari tag rilis.                 |
| tag `vX.Y.Z+N`    | Titik rilis, dibuat di commit `development` yang sudah hijau.        |

## Alur kerja harian

```bash
git checkout development && git pull
git checkout -b fix/issue-a        # atau feat/fitur-a
# ... kerja, PR ke development, CI hijau, review
```

Branch tidak menyentuh `version:` di `pubspec.yaml`. Nomor versi hanya diubah di PR rilis,
supaya tidak bentrok antar branch.

Branch yang belum siap **tetap di branch-nya**, tidak di-merge ke `development`.
Merge ke `development` berarti: kode ini ikut rilis berikutnya.

## Rilis

1. `development` sudah berisi semua yang mau dirilis, CI hijau.
2. PR kecil `chore/release-x.y.z`: naikkan `version: X.Y.Z+N` dan isi changelog.
3. Tag `vX.Y.Z+N` di commit itu, push tag → workflow prod build AAB dari tag tersebut.
4. Upload ke store (Play Console / TestFlight), smoke test.
5. `git checkout main && git merge --ff-only v<versi> && git push`.

`+N` naik setiap build yang diunggah, termasuk build ulang dengan kode yang sama.

## Hotfix

Sama seperti perbaikan biasa: cabang dari `development`, naikkan PATCH, lalu ulangi langkah rilis.
Tidak ada jalur khusus.

Syaratnya: `development` tidak boleh menyimpan fitur setengah jadi. Kalau suatu saat ada
hotfix urgent padahal ada fitur besar yang sudah di-merge dan belum mau dikirim, pilihannya
revert merge itu dulu, atau mulai pakai `release/*`. Belum perlu sekarang.

## Penegakan

Repo privat di plan free, jadi branch protection dan ruleset tidak tersedia (403).

- `development` adalah default branch GitHub, jadi PR baru otomatis mengarah ke sana.
- `main` hanya di-merge dengan `--ff-only`; kalau gagal, ada commit nyasar.

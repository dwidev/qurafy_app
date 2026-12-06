# Branching — Qurafy app

Keputusan 6 Des 2026: dua branch saja. `main` adalah trunk yang selalu bisa dirilis,
`release/x.y.z` dipotong saat freeze dan berumur pendek. `development` dihapus.

| Branch | Isi |
| --- | --- |
| `main` | Trunk, default branch. Semua kerja masuk ke sini lewat PR. Selalu bisa dirilis. |
| `release/x.y.z` | Potongan dari `main` saat mulai freeze. Hanya perbaikan, umur 1–3 hari. |
| `feat/*`, `fix/*` | Cabang pendek dari `main` (atau dari release branch saat freeze). |
| tag `vX.Y.Z+N` | Apa yang ada di store. Dibuat di commit release branch. |

`main` bukan cermin store — tag itu yang menjadi cermin. Dengan begitu tidak ada dua
branch yang harus dijaga identik.

## Alur harian

```bash
git checkout main && git pull
git checkout -b feat/nama-fitur
# ... kerja
# PR ke main, App CI wajib hijau
```

Branch tidak menyentuh `version:` di `pubspec.yaml`. Nomor versi hanya diubah di
release branch saat freeze, supaya tidak bentrok antar branch.

Fitur yang belum siap tetap di branch-nya, atau masuk `main` di belakang feature flag.
Jangan menahan rilis dengan branch panjang.

## Alur rilis

```
main ──cut──► release/1.0.0 ──freeze: version + CHANGELOG──► tag v1.0.0+1
                                                              │
                                                     CI build AAB prod
                                                              │
                                                  CEO unduh + unggah Play
                                                              │
                                            main ff ke release/1.0.0 (setelah upload)
```

1. `git checkout main && git pull && git checkout -b release/1.0.0`
2. PR perbaikan ke `release/1.0.0` saja. Fitur baru ditahan.
3. Di release branch: naikkan `version:` dan isi `CHANGELOG.md`.
4. Tag dan push (lihat `docs/release-playbook.md` untuk urutan lengkap).
5. Setelah upload store dikonfirmasi, `main` di-fast-forward ke release branch.
6. Release branch boleh dihapus.

## Hotfix

Potong `release/x.y.z` dari tag terakhir yang ada di store, naikkan PATCH, perbaiki,
tag, unggah, lalu fast-forward `main` setelah upload dikonfirmasi. Jangan hotfix
langsung di `main` tanpa tag.

## Penegakan

Repo privat di plan free, jadi branch protection dan ruleset tidak tersedia (403).

- `main` adalah default branch GitHub, jadi PR baru otomatis mengarah ke sana.
  Saat freeze, ubah base PR ke `release/x.y.z` secara manual.
- App CI berjalan untuk PR ke `main` dan `release/**`.
- Workflow prod menolak tag yang commit-nya bukan bagian dari `main` atau `release/*`.
- `tool/check_version.sh` menjaga agar nama tag sama dengan `version:` di pubspec.

# Khatam Bareng — Status "Tuntas": Spec Backend & Flutter

**Status:** keputusan produk §1 **sudah dikonfirmasi**. Implementasi **belum dimulai**.
**Wire contract induk:** `docs/api-contract.md` §3.20.
**Spec produk:** `docs/features/khatam-group.md` (§3.15/§3.16 riwayat, §5.1 label status).
**UI guide:** `docs/khatam-group-ui.md`.
**Kode backend:** `../qurafy-services` (`db/queries/group.sql`, `internal/group/`).
**Kode Flutter:** `lib/features/khatam_group/`.

---

## 1. Ringkasan & keputusan produk

Saat ini grup yang sudah tuntas (`khatam_groups.status = 'completed'`) **tetap dikirim sebagai grup aktif** karena `/groups/me` dan pengecekan "satu grup aktif" hanya melihat `group_members.membership_status`, bukan status grup. Akibatnya:

- user masih melihat grup tuntas di tab Bareng sebagai grup aktif;
- grup tuntas muncul **dua kali** (sebagai grup aktif dan sebagai kartu riwayat);
- user tidak bisa membuat/gabung grup baru (`409 ALREADY_IN_ACTIVE_GROUP`);
- tombol **Keluar grup** masih tersedia pada grup tuntas, dan kalau ditekan label riwayat berubah dari "Tuntas" menjadi "Keluar";
- aksi tulis (undang, ubah nama, susun ulang) masih tampil walau pasti ditolak server.

Prinsip yang diusulkan: **tuntas = terminal.** Grup tuntas keluar dari slot "grup aktif", menjadi catatan read-only di riwayat, dan tidak bisa ditinggalkan.

### 1.1 Keputusan yang mengikat

| #   | Pertanyaan                                     | Rekomendasi                                                                                                                                                         |
| --- | ---------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D1  | Apakah anggota otomatis "keluar" saat tuntas?  | **Tidak.** Baris `group_members` tetap `active`; yang berubah hanya definisi "grup aktif" (lihat D2). Roster, `memberCount`, progres, dan analitik tetap utuh.        |
| D2  | Apa definisi "grup aktif" milik user?          | `membership_status = 'active'` **DAN** `khatam_groups.status = 'active'`. Berlaku untuk `/groups/me`, pengecekan satu-grup-aktif, dan autoJoin.                       |
| D3  | Boleh keluar dari grup tuntas?                 | **Tidak.** `409 GROUP_NOT_ACTIVE`. Riwayat grup tuntas permanen; tidak ada aksi "hapus dari riwayat" untuk anggota.                                                  |
| D4  | Boleh aksi tulis setelah tuntas?               | **Tidak.** Ubah nama/target, undang, tutup/buka undangan, terima undangan, susun ulang papan → `409 GROUP_NOT_ACTIVE` (kecuali terima undangan tetap `409 INVITE_CLOSED`). |
| D5  | Grup berakhir dengan porsi `missed`?           | Saat `targetDate` lewat, tutup grup secara **lazy** menjadi `completed` walau `portionsDone < portionsTotal`. **Tanpa** aksi host "akhiri grup".                       |
| D6  | Label riwayat untuk tuntas sebagian?           | `completed` + `portionsDone >= portionsTotal` → **"Tuntas"**. `completed` + porsi kurang → **"Berakhir"**. Tidak menambah status baru di DB.                          |
| D7  | Grup `completed` yang terarsip lalu dipulihkan? | Setelah `SetStatus(active)`, jalankan ulang `CompleteIfFinished` agar kembali `completed`, bukan menjadi grup aktif dengan 100%.                                       |
| D8  | Undangan `pending` saat grup tuntas?           | **Hapus baris pending** pada transisi `active → completed` agar roster riwayat bersih.                                                                                |
| D9  | Layar perayaan khusus?                         | **Tidak perlu layar baru.** Pakai `KhatamCompleteCard` yang sudah ada + notifikasi `group_completed`. Grup pindah ke riwayat.                                         |
| D10 | Arsip otomatis 90 hari?                        | **Ditunda.** Klaim "90 hari tanpa kegiatan" dicabut dari kontrak & docs. Grup hanya masuk `archived` bila seluruh anggotanya keluar.                                  |
| D11 | Kapan overlay "grup selesai" tampil?           | **Setiap kali layar Detail grup dibuka** untuk grup `completed`. Sekali per kunjungan; tidak diputar ulang saat rebuild. Detail riwayat tidak memakai overlay.        |
| D12 | Perilaku tombol "Lihat statistik" di overlay?  | **Push di atas overlay**; overlay tetap ada. Kembali dari statistik → tombol "Selesai" masih tersedia.                                                                 |
| D13 | Host menghapus permanen grup tuntas?           | Tombol **"Hapus permanen grup"** di overlay (host-only), karena overlay selalu blocking. Anggota biasa tetap dua tombol.                                              |

> **Konsekuensi D1 + D2:** `GET /groups/{id}`, `GET /groups/{id}/analytics`, `GET /groups/{id}/relay-slots`, dan `POST /sessions` tetap memakai keanggotaan (`memberGroup`), sehingga analitik grup tuntas **tetap bisa dibuka** dari detail riwayat. Hanya `/groups/me`, create, dan join yang berubah.

---

## 2. Bukti kondisi sekarang

| Gejala                                | Lokasi                                                                                                                             |
| ------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| Grup tuntas tetap "grup aktif"        | `db/queries/group.sql` `FindActiveMembership` — tidak join `khatam_groups.status`; dipakai `internal/group/usecase/me.go`.           |
| Grup tuntas memblokir grup baru       | `internal/group/usecase/create.go` (`FindActiveByUser`), `invitations.go`, query `ListUserIDsWithActiveMembership` untuk autoJoin.   |
| Grup tampil dobel (aktif + riwayat)   | `db/queries/group.sql` `ListGroupHistoryForUser`: `m.membership_status = 'left' OR g.status IN ('completed','archived')`.            |
| Keluar dari grup tuntas diizinkan     | `internal/group/usecase/membership.go` `Leave()` tidak memeriksa `record.Status`.                                                    |
| Label berubah jadi "Keluar"           | `internal/group/usecase/history.go` `buildArchiveSummary` — `left` menang atas status grup.                                          |
| Restore menghidupkan lagi             | `internal/group/usecase/membership.go` `Restore()` set `active` tanpa syarat porsi.                                                  |
| Grup `missed` tidak pernah selesai    | `CompleteKhatamGroupIfFinished` mensyaratkan **semua** slot `done`; `settleRelayDeadlines` menandai slot lampau `missed`.            |
| Arsip 90 hari tidak berjalan         | Query `ListIdleActiveGroups` ada, tanpa pemanggil di `cmd/`/`internal/`. Diputuskan dicabut dari kontrak (D10).                       |
| Flutter tidak membaca `status`        | `KhatamGroup`/`GroupModel` tidak punya field `status`; `isComplete` ditebak dari `collectiveProgressPercent >= 100`.                 |
| Aksi tidak relevan tetap tampil       | `group_detail_view_page.dart` `_actionsZone` — keluar, undang, kelola, hapus tetap dirender saat tuntas.                            |

---

## 3. Perilaku yang diinginkan

### 3.1 Siklus hidup

```text
        host Start / auto-start
lobby ─────────────────────────▶ active ──(semua porsi done)──▶ completed
                                   │                                ▲
                                   │ semua anggota keluar           │ targetDate lewat (lazy, D5)
                                   ▼                                │
                                archived                            │
                                   │                                │
                                   └─ restore (D7) → active ─────────┘
```

`active` + `targetDate` lewat (D5) → `completed` (lazy saat `/me`, `/groups/{id}`, atau `/groups/history` dibaca).

### 3.2 Matriks aksi

| Aksi                        | `active` | `completed` | `archived` |
| --------------------------- | -------- | ----------- | ---------- |
| Lihat grup (`/me`)          | ya       | **tidak** (pindah ke riwayat) | tidak |
| Lihat detail + analitik     | ya       | ya, read-only | ya, read-only |
| Baca/catat sesi porsi       | ya       | tidak       | tidak      |
| Ambil porsi relay           | ya       | tidak       | tidak      |
| Undang / kelola undangan    | ya       | tidak       | tidak      |
| Ubah nama/target            | host     | tidak       | tidak      |
| Susun ulang papan           | host     | tidak       | tidak      |
| Keluar grup                 | ya       | **tidak**   | tidak      |
| Hapus permanen              | host     | host        | host       |
| Pulihkan                    | —        | —           | ya (D7)    |

---

## 4. Delta kontrak API

Perubahan yang harus ditulis ke `docs/api-contract.md`:

### 4.1 `GET /groups/me` (§3.20.1)

- `data.group` hanya berisi grup dengan `status = "active"` **dan** keanggotaan aktif. Grup `completed`/`archived` → `data.group: null`.
- Tambahkan catatan: "Grup yang sudah tuntas pindah ke riwayat (§3.20.15). `/me` tidak pernah mengembalikan grup non-aktif."

### 4.2 `DELETE /groups/{groupId}/membership` (§3.20.11)

- Tambah error `409 GROUP_NOT_ACTIVE` — grup `completed`/`archived` tidak bisa ditinggalkan.
- Perjelas: setelah tuntas, keanggotaan tetap tercatat agar roster & progres riwayat utuh (D1).

### 4.3 Endpoint tulis

| Endpoint                                     | Error baru saat grup non-aktif |
| -------------------------------------------- | ------------------------------ |
| `PATCH /groups/{groupId}`                    | `409 GROUP_NOT_ACTIVE`         |
| `POST /groups/{groupId}/relay-slots/regenerate` | `409 GROUP_NOT_ACTIVE`      |
| `POST /groups/{groupId}/invite` (+ close/reopen) | `409 GROUP_NOT_ACTIVE`     |
| `POST /groups/{groupId}/start`               | `409 GROUP_NOT_ACTIVE` (sebelum `GROUP_ALREADY_STARTED`) |
| `POST /groups/join`, terima undangan         | tetap `409 INVITE_CLOSED`      |
| `POST /groups/{groupId}/sessions`, take slot | `409 GROUP_NOT_ACTIVE`         |

### 4.4 `GroupArchiveSummary.status` (§3.20.15)

Tidak ada nilai baru. Tambahkan aturan turunan untuk label UI:

| Kondisi                                             | `status`    | Label UI   |
| --------------------------------------------------- | ----------- | ---------- |
| `portionsDone >= portionsTotal`                     | `completed` | Tuntas     |
| `portionsDone < portionsTotal` (ditutup targetDate) | `completed` | Berakhir   |
| pemanggil keluar sebelum tuntas                     | `left`      | Keluar     |
| seluruh anggota keluar (grup kosong)                | `archived`  | Diarsipkan |

### 4.5 Error register

Tambah `GROUP_NOT_ACTIVE` = `409`, pesan "group is no longer active".

### 4.6 Cabut klaim arsip 90 hari (D10)

- `Group.isArchived` (§3.20.0) dan `GroupArchiveSummary.status` (§3.20.15): hapus keterangan "arsip otomatis 90 hari tanpa kegiatan" — ganti menjadi "grup kosong setelah seluruh anggotanya keluar".
- `docs/features/khatam-group.md` §5.1: hapus baris arsip otomatis.
- Query `ListIdleActiveGroups` di `db/queries/group.sql` menjadi tidak terpakai → hapus, atau biarkan dengan komentar `shortcut:` bila job ditunda untuk rilis berikutnya.

### 4.7 Overlay grup selesai — tidak perlu endpoint baru

- Tidak ada endpoint baru. `POST /groups/{groupId}/sessions` cukup seperti sekarang; klien memicu `GET /groups/{groupId}` (`RefreshGroupDetail`) saat progres kolektif mencapai 100 untuk membaca `status`.
- `GET /groups/{groupId}` tetap boleh diakses anggota grup `completed` selama keanggotaan aktif (D1). Ini yang membuat overlay bisa tampil dari deep link/notifikasi.
- Notifikasi `group_completed` diarahkan ke `/khatam/groups/{id}`, bukan langsung ke riwayat, agar overlay muncul (D11).

---

## 5. Pekerjaan backend (`../qurafy-services`)

**Status: selesai di backend.** Migrasi `0059_group_members_active_slot.sql` menambah `group_members.active_slot` (default `true`) dan mengganti indeks unik menjadi `WHERE membership_status='active' AND active_slot`. Transisi ke `completed` mematikan slot seluruh anggota tanpa mengubah `membership_status`, sehingga roster/progres/analitik riwayat tetap utuh. Backfill menutup grup `completed`/`archived` yang sudah ada.

### Phase B1 — Bebaskan slot grup aktif

- [x] `db/queries/group.sql` `FindActiveMembership`: filter `active_slot` (dimatikan saat grup completed) — setara dengan join status, tanpa join tambahan.
- [x] Query batch `ListUserIDsWithActiveMembership` (autoJoin): filter yang sama.
- [x] Pastikan semua pemanggil `FindActiveByUser` (create, join, accept invitation) memakai semantik baru — tidak ada pemakaian lain.
- [x] Test: user dengan grup `completed` → `/groups/me` null; create/join grup baru sukses; user dengan grup `active` tetap ditolak `ALREADY_IN_ACTIVE_GROUP`.

### Phase B2 — Kunci aksi setelah tuntas

- [x] Helper `requireActiveGroup(record)` → `apperror.ErrGroupNotActive`.
- [x] Pakai di `Leave`, `UpdateSettings`, `SetPrivacy`, invite create/close/reopen, `RegenerateRelay`, `Start`, `TakeRelaySlot`, `RecordSession`.
- [x] `Leave`: guard status **sebelum** `members.Leave`.
- [x] Test: leave grup completed → `409 GROUP_NOT_ACTIVE`; membership tidak berubah; tidak ada `touch_activity`.

### Phase B3 — Penutupan grup saat `targetDate` lewat

- [x] Query baru `CompleteKhatamGroupAtTargetDate` (status `active` + `target_date < hari ini di TZ host` → `completed`).
- [x] Panggil lazy di `Me`, `Detail`, `History` (pola sama dengan `autoStartIfDue`), lalu `notifyGroupCompleted` pada transisi.
- [x] Test: grup dengan slot `missed` berubah `completed` setelah target lewat; label riwayat "Berakhir"; tidak menimpa `left`.

### Phase B4 — Konsistensi transisi

- [x] `Restore`: setelah set `active`, panggil `CompleteIfFinished`. Bila kembali `completed`, kembalikan grup completed (D7) dan jangan kirim notifikasi ganda.
- [x] Pada transisi `active → completed`, hapus semua baris `group_members` berstatus `pending` untuk grup itu (D8).
- [x] Hapus query `ListIdleActiveGroups` yang tidak terpakai (D10).

### Phase B5 — Kontrak & notifikasi

- [x] Update `docs/api-contract.md` §3.20.1, §3.20.11, §3.20.15, error register.
- [x] Cabut klaim arsip 90 hari dari `api-contract.md` dan `docs/features/khatam-group.md` (§4.6, D10).
- [x] Tambah `ErrGroupNotActive` di `pkg/apperror/errors.go`.
- [x] Pastikan payload `group_completed` tidak mengarahkan user ke detail grup aktif; arahkan ke riwayat atau tab Bareng.

---

## 6. Pekerjaan Flutter (`lib/features/khatam_group/`)

**Status:** F1, F2b, gerbang baca-saja di Detail, label riwayat, dan hapus permanen host sudah diimplementasikan. Penjagaan deep-link untuk layar Setelan/Undangan dan pemetaan ulang notifikasi belum dikerjakan.

### Phase F1 — Domain & data

- [x] Tambah enum `KhatamGroupStatus { active, completed, archived }` di `domain/entities/khatam_group.dart`, dengan `fromWire`.
- [x] `GroupModel.fromJson` membaca `status`; `toJson` menulisnya. Nilai tak dikenal → `active` (perilaku lama).
- [x] `KhatamGroup.isComplete` menjadi `status == completed` (hapus turunan dari persen). Pertahankan `collectiveProgressPercent` untuk tampilan.
- [x] Test: parsing `status` aktif/completed/archived; grup 100% tapi `status: active` **belum** dianggap tuntas.

### Phase F2 — Tab Bareng

- [x] `khatam_group_home_page`: bila `/groups/me` null, tampilkan keadaan kosong yang sudah ada. Tidak ada perubahan struktur.
- [x] Tidak perlu `GroupCompletedHome`: setelah BE, `/me` tidak pernah mengembalikan grup `completed`, jadi empty page + `_HistorySection` adalah tujuannya. Widget baru hanya akan menjadi kode mati.
- [x] Test widget/model: grup `completed` tidak lagi diperlakukan sebagai aktif (`isReadOnly`), gerbang aksi di Detail mengikuti `status`.

### Phase F2b — Overlay "Grup selesai" (F2.1)

**Alur yang dikonfirmasi:** user berada di layar Detail grup → overlay muncul → dua tombol: **Lihat statistik** dan **Selesai** → setelah "Selesai", user mendarat di layar tanpa grup aktif yang sudah memuat daftar riwayat (grup tuntas di posisi teratas).

- [x] Trigger: saat `GroupDetailState.group.status == completed` dan layar Detail selesai dimuat, tampilkan overlay sekali per kunjungan (`bool` di State). Tidak tampil saat `isLoading`, `group == null`, atau di Detail riwayat.
- [x] Transisi saat layar hidup: setelah sesi porsi terakhir tercatat (`collectiveProgressPercent` menjadi 100), dispatch `RefreshGroupDetail` agar `status` dari server terbaca; overlay muncul saat status berubah `completed`. Tanpa `RefreshGroupDetail`, status klien tetap `active`.
- [x] Overlay **blocking**: backdrop tidak menutup, tombol back sistem ditahan (`PopScope(canPop: false)`) — satu-satunya jalan keluar adalah dua tombol.
- [x] `Lihat statistik`: `context.push()` ke `GroupAnalyticsPage` (`/khatam/groups/{id}/analytics`) memakai `group.id`, `group.name`, `group.mode`, `group.memberCount`, `group.viewerIsHost` — sama seperti baris "Analitik grup" yang sudah ada. Overlay tetap hidup di bawahnya.
- [x] `Selesai`:
  - konteks tab: dispatch `RefreshMyGroup` → `/groups/me` null → `MyGroupEmpty` + `_HistorySection` (sudah ada, tidak perlu layar baru).
  - konteks deep link (`/khatam/groups/:id`): `context.go(AppRouter.khatamGroupListPath)`.
  - tambahkan callback `onGroupCompleted` dari `KhatamGroupStage` ke pemanggil, sejajar dengan `onGroupRemoved`/`onGroupGone`.
- [x] Overlay hanya di layar Detail grup; **Detail riwayat** (`/khatam/history/groups/:id`) tetap read-only tanpa overlay.
- [x] Syarat: BE B1 sudah rilis. Tanpa B1, `RefreshMyGroup` masih mengembalikan grup yang sama dan "Selesai" tidak berpindah layar.
- [x] Tombol "Lihat statistik" tetap berfungsi karena keanggotaan tidak dihapus (D1) — `GET /groups/{id}/analytics` masih mengizinkan anggota.
- [x] Aksesibilitas: fokus terkurung di overlay, label tombol terbaca screen reader, target sentuh ≥48dp.

### Phase F3 — Detail grup read-only

- [x] `GroupDetailView` memakai `group.status` untuk gerbang.
- [x] Saat `completed`: sembunyikan zona porsi terbuka, giliran berikutnya, keluar, undang, kelola, privacy, susun ulang, restore. Sisakan progres, anggota, dan analitik. `KhatamCompleteCard` di zona giliran **digantikan overlay** (F2b) — kartu lama bisa dipensiunkan bila tidak dipakai layar lain.
- [x] Overlay tetap tampil walau pengguna membuka Detail lewat tautan langsung/notifikasi; tidak ada jalan masuk ke Detail yang melewati overlay selama `status == completed`.
- [ ] `group_lobby_view` tidak berubah (`isStarted`).
- [ ] `group_settings_page` dan `khatam_group_manage_invite_page`: bila dibuka lewat deep link pada grup non-aktif, tampilkan state "Grup sudah tuntas" read-only, bukan form.
- [ ] `khatam_group_rotation_board_page`: non-aktif → banner "Papan tidak bisa diubah lagi", tanpa aksi ambil/susun ulang.

### Phase F4 — Riwayat & notifikasi

- [x] `GroupHistoryCard`: label mengikuti aturan §4.4 — "Tuntas" bila `portionsDone >= portionsTotal`, "Berakhir" bila kurang (tetap `status completed`).
- [x] Detail riwayat tetap read-only; pastikan tombol "Lihat analitik grup" berfungsi karena keanggotaan tidak dihapus (D1).
- [x] Detail riwayat: baris **"Hapus permanen grup"** host-only tetap ada untuk grup non-completed.
- [x] Riwayat `completed` membuka **layar Detail grup yang sama** (`/khatam/groups/{id}`), bukan halaman baru. Host menghapus dari overlay (D13). Riwayat `left`/`archived` tetap memakai Detail riwayat karena keanggotaannya sudah berakhir.
- [ ] Notifikasi `group_completed`: arahkan ke **layar Detail grup** `/khatam/groups/{id}` agar overlay tampil (D11), dengan fallback ke tab Bareng bila detail 404/403.
- [x] Setelah `LeaveGroupEvent` sukses / saat grup baru tuntas, muat ulang `MyGroupBloc` + `GroupHistoryBloc` agar grup pindah tab tanpa restart.

### Phase F5 — Copy & desain

Semua teks sentence case, tanpa warna baru (putih–hitam–hijau, `accent` hanya untuk penanda tuntas).

| Konteks              | Copy usulan                                                                                          |
| -------------------- | ---------------------------------------------------------------------------------------------------- |
| Overlay grup selesai | Judul: "Grup ini sudah tuntas" · Isi: "30 dari 30 porsi sudah dibaca bersama. Terima kasih sudah menemani." · Tombol sekunder: "Lihat statistik" · Tombol utama: "Selesai" |
| Overlay tuntas sebagian | Judul: "Grup ini sudah berakhir" · Isi: "24 dari 30 porsi tuntas. Sisa porsi tidak lagi bisa dikejar." |
| Kartu tuntas (home)  | Judul: "Grup ini sudah tuntas" · Isi: "30 dari 30 porsi sudah dibaca bersama. Riwayatnya tetap bisa kamu buka kapan saja." · CTA: "Buat grup baru" · Tautan: "Lihat riwayat" |
| Grup berakhir sebagian | Judul: "Grup ini sudah berakhir" · Isi: "24 dari 30 porsi tuntas. Sisa porsi tidak lagi bisa dikejar." |
| Detail read-only     | Catatan: "Grup sudah tuntas. Papan dan undangan tidak bisa diubah lagi."                              |
| Snackbar leave gagal | "Grup ini sudah tuntas, tidak bisa ditinggalkan."                                                     |
| Riwayat, aksi        | "Lihat analitik grup" (tetap) · tanpa aksi keluar                                                    |

---

## 7. Matriks test

| Lapisan  | Test                                                                 | Harapan                                              |
| -------- | -------------------------------------------------------------------- | ---------------------------------------------------- |
| BE query | `FindActiveMembership` dengan grup completed                         | tidak ditemukan                                      |
| BE usecase | Create/Join saat punya grup completed                              | sukses                                               |
| BE usecase | Create/Join saat punya grup active                                 | `ALREADY_IN_ACTIVE_GROUP` / `GROUP_HOST_LIMIT_EXCEEDED` |
| BE usecase | Leave grup completed                                               | `GROUP_NOT_ACTIVE`, membership tetap aktif           |
| BE usecase | Update/invite/regenerate/start/take/session pada completed          | `GROUP_NOT_ACTIVE`                                   |
| BE usecase | Restore grup archived yang semua porsi done                        | kembali `completed`, `/me` null                      |
| BE usecase | TargetDate lewat dengan slot missed                                | `completed`, label "Berakhir"                        |
| BE usecase | Pending invite saat transisi completed                             | baris pending terhapus, roster riwayat bersih        |
| BE usecase | History user dengan grup completed                                 | satu baris "Tuntas", bukan dobel dengan `/me`        |
| Flutter  | Parse `status`                                                     | enum benar, fallback `active`                        |
| Flutter  | `isComplete` dari status                                           | `active` + 100% → false                              |
| Flutter  | Widget home/detail status completed                                | aksi terlarang tidak dirender                        |
| Flutter  | Detail completed dibuka                                           | overlay muncul sekali, backdrop/back ditahan         |
| Flutter  | Overlay → "Lihat statistik" lalu kembali                          | analitik terbuka, overlay & tombol "Selesai" masih ada |
| Flutter  | Overlay → "Selesai" (tab)                                         | `/me` null → empty page + grup tuntas di riwayat     |
| Flutter  | Detail riwayat grup completed                                     | tidak ada overlay, read-only                          |
| Flutter  | Label history sebagian                                             | "Berakhir", bukan "Tuntas"                           |

---

## 8. Urutan rilis

1. **BE Phase B1** — wajib pertama; tanpa ini user tetap terjebak.
2. **Flutter F1 + F2 + F2b** — field `status`, keadaan tuntas, dan overlay "Selesai" → empty page.
3. **BE Phase B2** — menutup celah leave/tulis.
4. **Flutter F3 + F4** — detail read-only, label, deep link, hapus permanen di riwayat.
5. **BE B3/B4/B5 dan Flutter F5** — penutupan targetDate, restore, copy, pembersihan kontrak.

Rilis BE B1 tanpa Flutter aman: klien lama akan melihat `/groups/me` null dan masuk keadaan "belum punya grup"; grup tuntas sudah terlihat di riwayat.

---

## 9. Keputusan yang sudah dikonfirmasi

| Pertanyaan                                   | Keputusan                                                                 |
| -------------------------------------------- | ------------------------------------------------------------------------- |
| Grup dengan porsi `missed` saat targetDate   | Tutup **otomatis** (lazy) menjadi `completed`, tanpa aksi host lebih awal. |
| Undangan `pending` saat tuntas               | **Hapus baris pending** pada transisi completed.                          |
| Host menghapus permanen grup tuntas          | **Tetap boleh**, host-only, dengan konfirmasi.                            |
| Arsip otomatis 90 hari                       | **Ditunda**; klaim dicabut dari kontrak & docs.                           |
| Label tuntas sebagian                        | **"Berakhir"**.                                                           |
| Kapan overlay grup selesai tampil            | Setiap kali layar Detail grup completed dibuka (sekali per kunjungan).   |
| Tombol "Lihat statistik"                     | Push analitik di atas overlay; overlay tetap hidup.                       |
| Hapus permanen host                          | Aksi di overlay grup selesai, host-only.                                  |

Tidak ada pertanyaan produk tersisa. Langkah berikutnya: implementasi sesuai urutan §8.

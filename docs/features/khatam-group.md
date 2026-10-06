# Fitur: Khatam Bareng (Khatam Group) — Wire Shape & Endpoint

**Status:** TARGET CONTRACT. Belum ada implementasi backend; dokumen ini **spesifikasi** untuk tim backend agar API yang dibangun cocok dengan UI Flutter yang sudah jalan.

**Cakupan dokumen ini: MODE ESTAFET SAJA.** Mode **Khatam Bersama belum disertakan** — UI-nya belum disusun ulang, jadi wire shape-nya sengaja ditunda. Lihat §10.

**Rujukan:**

- Aturan & peta layar: `docs/khatam-group-ui.md`.
- Konvensi global (header, envelope, `camelCase`, error): `docs/api-contract.md` §0.
- Model Dart sumber kebenaran (bentuk field): `lib/features/khatam_group/domain/entities/*.dart`.
- Data contoh yang UI sudah konsumsi: `lib/features/khatam_group/presentation/cubit/group_dummy_data.dart`.

> **Catatan penting:** `docs/khatam-group-ui.md` masih memuat rencana lama. Yang **berlaku adalah kode sekarang**. Perbedaan yang perlu backend ketahui ada di §8 (Perbedaan dengan UI guide lama).

---

## 1. Ringkasan & prinsip

Satu pengguna **hanya mengikuti satu grup** (bukan daftar banyak grup). UI tab "Bareng" menampilkan grup tunggal itu, atau keadaan kosong. Karena itu endpoint utama berbentuk **"grup milikku"** (`/me`), bukan daftar.

**Aturan yang mengikat wire shape** (dari `khatam-group-ui.md` §2):

1. **Tanpa peringkat.** Jangan kirim field yang mengurutkan/membandingkan anggota.
2. **Consent menentukan angka.** Anggota tanpa consent **tidak** dikirim angkanya — bukan `0`. Pakai `hasConsent` + `progressPercent` (nullable).
3. **Mode terkunci** setelah grup dibuat — tak ada endpoint ganti mode.
4. **Konten pribadi tak bocor** ke grup (refleksi, catatan tadabbur tidak ada di payload grup).
5. **`missed` netral** — tidak ada makna "gagal".
6. **Detail ringan, papan penuh terpisah.** `GET /groups/{id}` hanya kirim **potongan** (`relaySlots` terdekat + `openRelaySlots` + `openRelayCount`). Papan lengkap lewat endpoint **berpaginasi** §3.4.

**Konvensi:** namespace `camelCase`, envelope `{"code","message","data"}` mengikuti `api-contract.md` §0. Base: `/api/v1`.

---

## 2. Model data (kamus field)

### 2.1 `Group`

| Field                       | Tipe                   | Nullable           | Catatan                                                                                   |
| --------------------------- | ---------------------- | ------------------ | ----------------------------------------------------------------------------------------- |
| `id`                        | string                 | tidak              | ID grup.                                                                                  |
| `name`                      | string                 | tidak              | Muncul di notifikasi & layar kunci. Tak boleh kosong.                                     |
| `mode`                      | string                 | tidak              | Terkunci setelah dibuat. **Sementara hanya `"estafet"`** (mode `bersama` menyusul — §10). |
| `targetDate`                | string (ISO-8601 date) | tidak              | Tanggal target. Sisa hari dihitung klien.                                                 |
| `memberCount`               | int                    | tidak              | Jumlah anggota (angka, bukan daftar).                                                     |
| `collectiveProgressPercent` | int (0–100)            | tidak              | Progres kolektif. **Bukan** angka pribadi.                                                |
| `isArchived`                | bool                   | tidak              | Arsip bila 90 hari tanpa kegiatan. Default `false`.                                       |
| `isHost`                    | bool                   | tidak              | Apakah pemanggil host grup ini.                                                           |
| `isStarted`                 | bool                   | tidak              | `false` = masih ruang tunggu (lobby). Porsi/progres belum jalan.                          |
| `previewMembers`            | array `GroupMember`    | tidak (boleh `[]`) | Cuplikan anggota (mis. 5 pertama) untuk tumpukan avatar di kartu. Bukan daftar lengkap.   |

> `targetRange` (rentang target khusus mode Bersama) **tidak ada di dokumen ini** karena mode Bersama belum dicakup — lihat §10.

### 2.2 `GroupMember`

| Field             | Tipe        | Nullable | Catatan                                                                                                                        |
| ----------------- | ----------- | -------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `id`              | string      | tidak    | ID pengguna.                                                                                                                   |
| `name`            | string      | tidak    | Nama tampil.                                                                                                                   |
| `isHost`          | bool        | tidak    | Host grup.                                                                                                                     |
| `isMe`            | bool        | tidak    | Anggota ini adalah pemanggil. Klien memakai ini untuk mengenali "giliranmu".                                                   |
| `hasConsent`      | bool        | tidak    | Consent visibilitas progres. Bawaan `false`.                                                                                   |
| `progressPercent` | int (0–100) | **ya**   | **Hanya bermakna bila `hasConsent` `true`.** Bila `false`, kirim `null` (atau field boleh dihilangkan) — **jangan kirim `0`**. |

> Klien memaksa: `visibleProgress = hasConsent ? progressPercent : null`. UI menampilkan `"Tersembunyi"` saat `null`.

### 2.3 `RelaySlot` (mode Estafet)

| Field            | Tipe                                                   | Nullable | Catatan                                                                                                                |
| ---------------- | ------------------------------------------------------ | -------- | ---------------------------------------------------------------------------------------------------------------------- |
| `id`             | string                                                 | tidak    |                                                                                                                        |
| `dayNumber`      | int                                                    | tidak    | Nomor hari (mis. 2).                                                                                                   |
| `date`           | string (ISO-8601 date)                                 | tidak    | Tanggal porsi.                                                                                                         |
| `timeRange`      | string                                                 | tidak    | Slot jam, mis. `"05:00 – 14:00"`.                                                                                      |
| `verseRange`     | string                                                 | tidak    | Label, mis. `"Al-Baqarah 21 – 141"`.                                                                                   |
| `startSurah`     | int                                                    | **ya**   | Data terstruktur tujuan, agar kartu bisa tampil nama surah Arab, halaman, juz, jumlah ayat tanpa parsing `verseRange`. |
| `startVerse`     | int                                                    | ya       |                                                                                                                        |
| `endSurah`       | int                                                    | ya       |                                                                                                                        |
| `endVerse`       | int                                                    | ya       |                                                                                                                        |
| `startPage`      | int                                                    | ya       |                                                                                                                        |
| `endPage`        | int                                                    | ya       |                                                                                                                        |
| `startJuz`       | int                                                    | ya       |                                                                                                                        |
| `verseCount`     | int                                                    | ya       | Jumlah ayat porsi.                                                                                                     |
| `status`         | `"scheduled"` \| `"running"` \| `"done"` \| `"missed"` | tidak    | `missed` netral.                                                                                                       |
| `holderName`     | string                                                 | **ya**   | Nama pemegang bila consent ada. `null` + `isHidden:false` = "Belum dipegang".                                          |
| `isHidden`       | bool                                                   | tidak    | Pemegang ada tapi tanpa consent → UI tampil "Tersembunyi". Default `false`.                                            |
| `isOpenForRelay` | bool                                                   | tidak    | Porsi terbuka untuk diambil → UI menampilkan tombol "Ambil". Default `false`. Lihat aturan di bawah.                   |

> Papan **selalu urut waktu** (hari → jam). Klien tidak mengelompokkan per anggota; backend cukup kirim urut, atau klien urutkan.

#### Aturan "Bagian terbuka" (`isOpenForRelay`)

**Definisi:** `isOpenForRelay: true` berarti porsi itu **belum ada pemegangnya** dan **boleh diambil siapa pun**. Server yang menetapkan nilainya — saat porsi terjadwal tidak di-assign ke anggota mana pun.

Jangan tertukar dua hal berikut:

| Keadaan                                 | `holderName` | `isHidden` | `isOpenForRelay` | Yang tampil di UI                                               |
| --------------------------------------- | ------------ | ---------- | ---------------- | --------------------------------------------------------------- |
| **Terbuka** (bisa diambil)              | `null`       | `false`    | **`true`**       | Kartu di zona **"Bagian terbuka"** + tombol **"Ambil"**.        |
| **Belum dipegang** (tidak bisa diambil) | `null`       | `false`    | `false`          | Label `holderLabel` = **"Belum dipegang"**, tanpa tombol ambil. |
| Pemegang tersembunyi                    | `null`       | `true`     | `false`          | Label **"Tersembunyi"**.                                        |
| Ada pemegang (consent)                  | nama         | `false`    | `false`          | Nama pemegang.                                                  |

**Pemicu:** porsi menjadi terbuka karena **belum ada pemegang** — bukan karena porsi terlewat. (Porsi `missed` tetap netral, tak otomatis jadi terbuka.)

**Setelah diambil:** porsi **langsung jadi milik pengambil** — `status: "running"`, `holderName` = pengambil, `isOpenForRelay: false`. Papan dimuat ulang. Lihat §3.6.

**Di UI:** di layar Detail, porsi terbuka dikirim terpisah sebagai `openRelaySlots` (§3.3) dan tampil di bilah **"Bagian terbuka"** — selalu terlihat selama ada porsi terbuka (apa pun keadaan giliran pengguna). Papan giliran penuh (semua hari) diambil dari endpoint berpaginasi §3.4.

<!-- Mode Bersama (BersamaToday / BersamaAggregate) sengaja belum didokumentasikan — lihat §10. -->

---

## 3. Endpoint

Semua endpoint di bawah **Protected** (`Authorization: Bearer <accessToken>`), plus header API Security & `X-Timezone` (lihat `api-contract.md` §0).

### 3.1 Ambil grup milikku

`GET /api/v1/khatam/groups/me`

**Description:** Grup yang diikuti pemanggil saat ini. Karena satu pengguna = satu grup, ini satu objek atau `null`.

**Response `200`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "group": {
      "id": "grp-estafet-1",
      "name": "Khatam Keluarga",
      "mode": "estafet",
      "targetDate": "2026-10-06",
      "memberCount": 5,
      "collectiveProgressPercent": 42,
      "isArchived": false,
      "isHost": true,
      "isStarted": true,
      "previewMembers": [
        {
          "id": "m-1",
          "name": "Kamu",
          "isHost": true,
          "isMe": true,
          "hasConsent": true,
          "progressPercent": 46
        },
        {
          "id": "m-2",
          "name": "Aisyah",
          "isHost": false,
          "isMe": false,
          "hasConsent": true,
          "progressPercent": 61
        },
        {
          "id": "m-3",
          "name": "Fajar",
          "isHost": false,
          "isMe": false,
          "hasConsent": false,
          "progressPercent": null
        }
      ]
    }
  }
}
```

**Belum punya grup:**

```json
{ "code": "200", "message": "success", "data": { "group": null } }
```

> Klien memetakan `data.group == null` → keadaan **kosong** (layar pembuka "apa itu Khatam Bareng" + tombol buat/gabung).

---

### 3.2 Buat grup

`POST /api/v1/khatam/groups`

**Auth:** Bearer. **Khusus host** (backend mengecek entitlement host bila group khatam masuk gating Pro — lihat `backend-subscription-next-features-spec.md`).

**Request:**

```json
{
  "name": "Khatam Keluarga",
  "mode": "estafet",
  "targetDate": "2026-10-06",
  "timezone": "Asia/Jakarta",
  "inviteUserIds": ["u-aisyah", "u-fajar"]
}
```

| Field           | Wajib | Catatan                                                                                  |
| --------------- | ----- | ---------------------------------------------------------------------------------------- |
| `name`          | ya    | Tak boleh kosong/kosong-spasi.                                                           |
| `mode`          | ya    | Sementara hanya `"estafet"`. (`bersama` menyusul — §10.)                                 |
| `targetDate`    | ya    | Harus > hari ini.                                                                        |
| `timezone`      | ya    | IANA, default dari perangkat.                                                            |
| `inviteUserIds` | tidak | Pengguna yang langsung diundang saat buat. Pembuat otomatis jadi host & anggota pertama. |

**Response `201`:** `data` = objek `Group` lengkap, dengan `isHost: true`, `isStarted: false`, `previewMembers` = pembuat + yang diundang.

> Setelah ini UI langsung masuk **ruang tunggu** (lobby): QR/kode undangan + daftar anggota, sampai host menekan Start. Lihat §3.5.

**Error:** `422 GROUP_NAME_REQUIRED` · `422 GROUP_MODE_UNSUPPORTED` (mode selain `estafet`) · `422 GROUP_TARGET_DATE_INVALID`.

---

### 3.3 Detail grup (data per layar)

`GET /api/v1/khatam/groups/{groupId}`

**Response `200`** — payload digabung supaya satu panggilan cukup untuk layar Detail:

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "group": {
      "id": "grp-estafet-1",
      "mode": "estafet",
      "isStarted": true,
      "...": "..."
    },
    "members": [
      {
        "id": "m-1",
        "name": "Kamu",
        "isHost": true,
        "isMe": true,
        "hasConsent": true,
        "progressPercent": 46
      }
    ],
    "relaySlots": [
      {
        "id": "slot-3",
        "dayNumber": 2,
        "date": "2026-09-13",
        "timeRange": "05:00 – 14:00",
        "verseRange": "Al-Baqarah 41 – 60",
        "startSurah": 2,
        "startVerse": 41,
        "endSurah": 2,
        "endVerse": 60,
        "startPage": 5,
        "endPage": 7,
        "startJuz": 1,
        "verseCount": 20,
        "status": "running",
        "holderName": "Kamu",
        "isHidden": false,
        "isOpenForRelay": false
      }
    ],
    "openRelaySlots": [
      {
        "id": "slot-6",
        "dayNumber": 4,
        "date": "2026-09-15",
        "timeRange": "14:00 – 20:00",
        "verseRange": "Ali Imran 1 – 30",
        "startSurah": 3,
        "startVerse": 1,
        "endSurah": 3,
        "endVerse": 30,
        "startPage": 9,
        "endPage": 11,
        "startJuz": 3,
        "verseCount": 30,
        "status": "scheduled",
        "holderName": null,
        "isHidden": false,
        "isOpenForRelay": true
      }
    ],
    "openRelayCount": 7
  }
}
```

**Tiga sumber porsi (mode Estafet):**

| Field            | Isi                                                                                                                                | Dipakai layar Detail untuk                                                     |
| ---------------- | ---------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| `relaySlots`     | **Potongan** giliran: porsi "hari ini / giliranku" + beberapa giliran terdekat (mis. sampai ~4 berikutnya). **Bukan** papan penuh. | Hero ("giliranku hari ini", "Giliran sisa") + daftar **"Giliran berikutnya"**. |
| `openRelaySlots` | **Sebagian** porsi terbuka (mis. **5 terdekat**).                                                                                  | Bilah geser **"Bagian terbuka"** + tombol "Ambil".                             |
| `openRelayCount` | Angka **total** porsi terbuka (mis. `7`), walau `openRelaySlots` cuma berisi 5.                                                    | Badge jumlah di label "Bagian terbuka".                                        |

> **Papan giliran penuh** (semua hari/porsi) **tidak** dikirim di detail — diambil layar **Papan Giliran** lewat endpoint berpaginasi §3.4. Ini menjaga response detail tetap ringan.

**Aturan payload (mode Estafet):**

| Field            | Grup berjalan (`isStarted:true`) | Ruang tunggu (`isStarted:false`)            |
| ---------------- | -------------------------------- | ------------------------------------------- |
| `relaySlots`     | potongan giliran (lihat di atas) | `[]`                                        |
| `openRelaySlots` | sebagian porsi terbuka           | `[]`                                        |
| `openRelayCount` | total terbuka (`0` bila tak ada) | `0`                                         |
| `members`        | daftar anggota                   | anggota yang sudah bergabung (roster lobby) |

> **Catatan klien:** porsi terbuka bisa muncul di **kedua** daftar (`relaySlots` potongan bila kebetulan termasuk, dan `openRelaySlots`). Klien **menyaring** porsi terbuka dari daftar "Giliran berikutnya" agar tidak dobel — perilaku ini sudah ada di kode. Backend cukup kirim kedua field sesuai isinya.

**Error:** `404 GROUP_NOT_FOUND` · `403 GROUP_NOT_MEMBER`.

---

### 3.4 Papan giliran penuh (Estafet, berpaginasi)

`GET /api/v1/khatam/groups/{groupId}/relay-slots?page=1&limit=20&status=all`

Dipakai layar **Papan Giliran** (`khatam_group_rotation_board_page`). Ini sumber **papan penuh** — detail grup hanya kirim potongan (§3.3).

**Query:**

| Param    | Default | Catatan                                                                                             |
| -------- | ------- | --------------------------------------------------------------------------------------------------- |
| `page`   | `1`     | Halaman (1-based).                                                                                  |
| `limit`  | `20`    | Jumlah per halaman. Maks ditentukan backend (mis. 100).                                             |
| `status` | `all`   | Filter opsional: `scheduled` \| `running` \| `done` \| `missed` \| `open` (porsi terbuka) \| `all`. |
| `date`   | —       | Opsional, `YYYY-MM-DD`, untuk lompat ke satu hari tertentu.                                         |

**Response `200`** — mengikuti envelope paginasi `api-contract.md` §0: `data` = **array** `RelaySlot` (urut waktu), plus key sibling `pagination`:

```json
{
  "code": "200",
  "message": "success",
  "data": [
    { "id": "slot-1", "dayNumber": 1, "date": "2026-09-12", "...": "..." }
  ],
  "pagination": {
    "page": 1,
    "limit": 20,
    "totalItems": 63,
    "totalPages": 4,
    "hasNextPage": true
  }
}
```

**Error:** `403 GROUP_NOT_MEMBER`.

---

### 3.5 Mulai grup (host, dari ruang tunggu)

`POST /api/v1/khatam/groups/{groupId}/start`

**Auth:** Bearer + host. Memindahkan grup dari ruang tunggu ke berjalan: porsi/progres mulai dihitung.

**Response `200`:** `data` = `Group` dengan `isStarted: true`.

**Error:** `403 GROUP_HOST_ONLY` · `409 GROUP_ALREADY_STARTED` · `422 GROUP_EMPTY` (bila syarat minimal anggota belum terpenuhi).

---

### 3.6 Ambil porsi relay ("Bagian terbuka")

`POST /api/v1/khatam/groups/{groupId}/relay-slots/{slotId}/take`

**Auth:** Bearer + anggota grup. Porsi harus `isOpenForRelay: true`.

**Semantik:** porsi **langsung menjadi milik pemanggil** — tak ada langkah konfirmasi kedua. Harus **atomik**: bila dua anggota menekan "Ambil" hampir bersamaan, tepat satu yang berhasil, yang lain menerima `409 RELAY_SLOT_ALREADY_TAKEN`.

**Response `200`:** `data` = `RelaySlot` setelah diambil (`status: "running"`, `holderName` = pemanggil, `isOpenForRelay: false`).

> Klien memuat ulang data Detail (atau papan) setelah sukses dan menampilkan snackbar netral _"Giliran diambil. Sekarang milikmu."_

**Error:** `409 RELAY_SLOT_ALREADY_TAKEN` · `409 RELAY_SLOT_NOT_OPEN` · `403 GROUP_NOT_MEMBER`.

---

### 3.7 Kelola undangan (host)

**Ambil info undangan:**

`GET /api/v1/khatam/groups/{groupId}/invite`

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "code": "GRP-8FA2-31KD",
    "inviteLink": "https://qurafy.app/join/GRP-8FA2-31KD",
    "isClosed": false,
    "closedAt": null,
    "validUntil": "2026-09-20T14:00:00Z"
  }
}
```

| Field        | Catatan                                                                                              |
| ------------ | ---------------------------------------------------------------------------------------------------- |
| `code`       | Kode unik undangan, format `GRP-XXXX-XXXX`.                                                          |
| `inviteLink` | Tautan yang di-QR-kan & dibagikan.                                                                   |
| `isClosed`   | `true` = host sudah menekan "Stop undangan". **Grup tetap jalan**; hanya penerimaan anggota ditutup. |
| `validUntil` | Batas undangan. (Guide lama menyebut `startDate + 7 hari`; konfirmasi ke produk — lihat §8.)         |

**Stop undangan (host):**

`POST /api/v1/khatam/groups/{groupId}/invite/close`

**Response `200`:** `data` = objek undangan dengan `isClosed: true`, `closedAt` terisi.

> Padanannya di UI: tombol **"Stop undangan"** → dialog konfirmasi → sukses menampilkan kartu undangan **redup** + badge "Undangan ditutup". **Grup tidak berhenti** — jangan ubah `isStarted`.

**Buka undangan lagi (opsional, host):**

`POST /api/v1/khatam/groups/{groupId}/invite/reopen` → `isClosed: false`.

**Error:** `403 GROUP_HOST_ONLY` · `409 INVITE_ALREADY_CLOSED` · `409 INVITE_WINDOW_EXPIRED`.

---

### 3.8 Gabung lewat kode / tautan

`POST /api/v1/khatam/groups/join`

**Request:**

```json
{
  "code": "GRP-8FA2-31KD",
  "personalPlanAction": "keep"
}
```

| Field                | Catatan                                                                                                                                                                    |
| -------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `code`               | Kode dari deep link / tempel manual.                                                                                                                                       |
| `personalPlanAction` | `keep` (bawaan) \| `pause`. Muncul hanya bila pengguna punya rencana pribadi aktif. `pause` memakai kuota jeda paket (lihat `backend-subscription-next-features-spec.md`). |

**Response `200`:** `data` = `Group` yang diikuti.

**Error (dipetakan ke layar, lihat `khatam-group-ui.md` §5):**

| Error code                  | Pesan UI                                                 |
| --------------------------- | -------------------------------------------------------- |
| `404 INVITE_CODE_NOT_FOUND` | Token tidak valid / kedaluwarsa → minta tautan baru.     |
| `409 GROUP_FULL`            | "Grup sudah penuh" — tanpa tombol coba lagi.             |
| `409 INVITE_CLOSED`         | "Undangan sudah ditutup" — jelaskan window.              |
| `422 PAUSE_QUOTA_EXCEEDED`  | Pesan dari server apa adanya + tawarkan **Tetap jalan**. |

> Bila kedatangan anggota mengakibatkan pembagian porsi dihitung ulang, kembalikan penanda (mis. `data.portionsRecalculated: true`) → klien menampilkan **snackbar netral** "Pembagian porsi diperbarui." **Tanpa** push.

---

### 3.9 Pengaturan grup (host)

**Ubah nama & tanggal target:**

`PATCH /api/v1/khatam/groups/{groupId}`

```json
{ "name": "Khatam Keluarga Baru", "targetDate": "2026-10-20" }
```

Field opsional — kirim hanya yang berubah. **`mode` TIDAK boleh** ada di sini (terkunci).

**Response `200`:** `data` = `Group` terbaru. **Error:** `403 GROUP_HOST_ONLY` · `422 GROUP_NAME_REQUIRED` · `422 GROUP_TARGET_DATE_INVALID`.

---

### 3.10 Privasi (consent) — semua anggota

`PUT /api/v1/khatam/groups/{groupId}/privacy`

```json
{ "visibilityOn": true }
```

**Auth:** Bearer + anggota (semua anggota, **bukan** host-only). Mengatur apakah progres pribadi pemanggil ditampilkan ke grup.

**Response `200`:** `data` = `{ "visibilityOn": true }`.

> Di UI ini layar **Privasi** tersendiri (dibuka dari ikon gear di header Detail).

---

### 3.11 Keluar grup

`DELETE /api/v1/khatam/groups/{groupId}/membership`

**Auth:** Bearer + anggota. Riwayat bacaan **pribadi tidak dihapus** — hanya keanggotaan grup.

**Response `204`** (tanpa body) atau `200` `data: null`.

> Wording dialog konfirmasi UI (dari kode, `group_detail_view.dart`): judul _"Keluar dari grup ini?"_, isi _"Kamu bisa bergabung lagi lewat tautan undangan baru. Kemajuan yang sudah tercatat tetap tersimpan untukmu."_

---

### 3.12 Pulihkan grup arsip

`POST /api/v1/khatam/groups/{groupId}/restore`

**Response `200`:** `data` = `Group` dengan `isArchived: false`. Riwayat kemajuan tetap utuh.

**Error:** `409 GROUP_NOT_ARCHIVED` · `403 GROUP_NOT_MEMBER`.

---

### 3.13 Cari pengguna (untuk undang manual di Buat Grup)

`GET /api/v1/khatam/groups/user-search?q=ais&excludeIds=u-fajar`

**Response `200`:** `data` = array `GroupMember` (semua `hasConsent:false`, tanpa progres — consent diatur anggota sendiri, bukan saat diundang).

> Kueri kosong → klien menampilkan ajakan mengetik (bukan seluruh direktori). Backend boleh mengembalikan `[]`.

---

## 4. Register error (ringkas)

| Code                        | HTTP | Kapan                                                  |
| --------------------------- | ---- | ------------------------------------------------------ |
| `GROUP_NOT_FOUND`           | 404  | `groupId` tak ada.                                     |
| `GROUP_NOT_MEMBER`          | 403  | Pemanggil bukan anggota.                               |
| `GROUP_HOST_ONLY`           | 403  | Aksi host dijalankan non-host.                         |
| `GROUP_ALREADY_STARTED`     | 409  | Start grup yang sudah jalan.                           |
| `GROUP_NOT_ARCHIVED`        | 409  | Restore grup yang tidak arsip.                         |
| `GROUP_NAME_REQUIRED`       | 422  | Nama kosong.                                           |
| `GROUP_TARGET_DATE_INVALID` | 422  | Tanggal target invalid/lewat.                          |
| `GROUP_MODE_UNSUPPORTED`    | 422  | Mode selain `estafet` (mode `bersama` belum didukung). |
| `INVITE_CODE_NOT_FOUND`     | 404  | Kode undangan tak dikenal.                             |
| `INVITE_CLOSED`             | 409  | Undangan ditutup host.                                 |
| `INVITE_WINDOW_EXPIRED`     | 409  | Lewat masa berlaku.                                    |
| `INVITE_ALREADY_CLOSED`     | 409  | Stop ulang undangan yang sudah tutup.                  |
| `GROUP_FULL`                | 409  | Melebihi kapasitas (lihat gating Pro, mis. maks 50).   |
| `RELAY_SLOT_ALREADY_TAKEN`  | 409  | Porsi sudah dipegang.                                  |
| `RELAY_SLOT_NOT_OPEN`       | 409  | Porsi tidak terbuka untuk relay.                       |
| `PAUSE_QUOTA_EXCEEDED`      | 422  | Gabung dengan `pause` melebihi kuota jeda.             |

Format envelope error mengikuti `api-contract.md` §0.

---

## 5. Pemetaan layar → endpoint

| Layar (kode)                                             | Endpoint utama                                                                                                     |
| -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| Daftar "Bareng" (`khatam_group_home_page`)               | `GET /groups/me`                                                                                                   |
| Buat grup (`create_group_page`)                          | `POST /groups`, `GET /groups/user-search`                                                                          |
| Ruang tunggu host (`GroupLobbyView`)                     | payload dari `GET /groups/{id}`, `POST /groups/{id}/start`                                                         |
| Detail grup (`group_detail_view`)                        | `GET /groups/{id}` (potongan `relaySlots` + `openRelaySlots` + `openRelayCount`), `POST .../relay-slots/{id}/take` |
| Papan giliran penuh (`khatam_group_rotation_board_page`) | `GET /groups/{id}/relay-slots?page=&limit=` (berpaginasi), `POST .../take`                                         |
| Kelola undangan (`khatam_group_manage_invite_page`)      | `GET /groups/{id}/invite`, `POST .../close`, `POST .../reopen`                                                     |
| Privasi (`khatam_group_privacy_page`)                    | `PUT /groups/{id}/privacy`                                                                                         |
| Pengaturan grup (`khatam_group_settings_page`)           | `PATCH /groups/{id}`                                                                                               |
| Keluar grup (gerbang di Detail)                          | `DELETE /groups/{id}/membership`                                                                                   |
| Pulihkan grup arsip                                      | `POST /groups/{id}/restore`                                                                                        |
| Gabung via QR/kode (`scan_qr_page`)                      | `POST /groups/join`                                                                                                |

---

## 6. Catatan implementasi klien (yang sudah ada)

- **Cubit lokal** (`GroupDetailCubit`, `MyGroupCubit`) saat ini membaca `GroupDummyData`. Ketika API siap, ganti pemanggilan dummy dengan use case/repository — tanda tangan model sudah disiapkan agar **wire shape = model Dart 1:1**.
- **Field turunan** (jangan dikirim backend, dihitung klien): `daysRemaining`, `visibleProgress`, `holderLabel`, `initials`.
- **`previewMembers`** hanya untuk tumpukan avatar di kartu, bukan daftar lengkap.
- **Porsi terbuka kini object sendiri** (`openRelaySlots`) di Detail, bukan bagian dari `relaySlots` penuh. Klien masih menyaring porsi terbuka dari daftar "Giliran berikutnya" agar tidak dobel bila kebetulan ikut di `relaySlots`.
- **Papan penuh** diambil terpisah & berpaginasi (§3.4); Detail tak pernah menerima seluruh papan.

---

## 7. Kriteria penerimaan (backend)

- [ ] `GET /groups/me` mengembalikan grup tunggal atau `null`.
- [ ] Anggota tanpa consent → `progressPercent: null` (bukan `0`); UI menampilkan "Tersembunyi".
- [ ] Mode `estafet` → `relaySlots` terisi (potongan) saat grup berjalan, `[]` saat ruang tunggu.
- [ ] Detail mengirim `openRelaySlots` (sebagian, mis. 5 terdekat) + `openRelayCount` (total); `[]`/`0` di ruang tunggu.
- [ ] Papan giliran penuh lewat `GET .../relay-slots` berpaginasi (`page`/`limit`), envelope `pagination` sesuai `api-contract.md` §0.
- [ ] Ruang tunggu (`isStarted:false`) → tak ada porsi/progres berjalan.
- [ ] Mode selain `estafet` ditolak `422 GROUP_MODE_UNSUPPORTED` untuk sementara.
- [ ] "Bagian terbuka": `isOpenForRelay: true` hanya saat porsi **belum ada pemegang**; ambil → langsung `running` milik pengambil & atomik.
- [ ] Stop undangan **tidak** mengubah `isStarted` (grup tetap jalan).
- [ ] Tak ada field yang mengurutkan/memeringkat anggota.
- [ ] Error codes sesuai §4.

---

## 8. Perbedaan dengan `docs/khatam-group-ui.md` (guide lama)

Guide lama belum diperbarui; **yang berlaku adalah kode**. Yang perlu backend ketahui:

| Topik                                     | Guide lama                  | Kode sekarang                                                                                                                                                        |
| ----------------------------------------- | --------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Visibilitas kemajuan                      | Bagian "Pengaturan grup"    | Layar **Privasi** terpisah (gear di header Detail), `PUT /groups/{id}/privacy`.                                                                                      |
| Aksi keluar grup                          | Di "Pengaturan grup"        | **Gerbang tersendiri di luar daftar** pengaturan, di Detail.                                                                                                         |
| Kelola undangan                           | Tautan + "Batalkan token"   | Kartu undangan **QR + kode + tautan** (sama seperti lobby host) + tombol **"Stop undangan"** dengan dialog konfirmasi; QR tetap tampil tapi diredupkan saat ditutup. |
| Pengaturan grup                           | Visibilitas + keluar        | **Hanya** kelola identitas: nama + tanggal target (`PATCH /groups/{id}`).                                                                                            |
| "Kelola undangan"/"Undang anggota" (host) | —                           | Hanya **host** yang melihat baris pengaturan ini.                                                                                                                    |
| Porsi terbuka di Detail                   | Dicampur dalam daftar porsi | **Object sendiri** `openRelaySlots` (+ `openRelayCount`), sebagian saja (§3.3).                                                                                      |
| Papan giliran penuh                       | Satu daftar panjang         | Endpoint **berpaginasi** `GET .../relay-slots?page=&limit=` (§3.4); detail tak lagi kirim seluruh papan.                                                             |
| Mode Bersama                              | Sudah dirancang penuh       | **Belum dicakup** — endpoint `bersamaToday`/`bersamaAggregate` sengaja ditunda sampai UI-nya disusun ulang (§10).                                                    |

---

## 9. Yang belum diputuskan (perlu konfirmasi produk)

1. **Masa berlaku undangan:** guide lama `startDate + 7 hari`; kode sekarang hanya punya flag `isClosed`. Finalkan aturan (`validUntil` mana yang benar?).
2. **Kapasitas grup:** guide Pro menyebut maks 50 (termasuk host). Konfirmasi apakah Free/Pro beda.
3. **Rekalkulasi porsi** saat anggota baru bergabung (Estafet): apakah server menghitung ulang, dan apakah ada penanda response.
4. **Timezone:** apakah pembagian hari/slot memakai `X-Timezone` pemanggil atau timezone grup (disimpan saat buat).
5. **Ukuran potongan Detail:** `openRelaySlots` = 5 dan `relaySlots` ~4 giliran terdekat masih usulan — finalkan angkanya (boleh backend kirim konstanta yang sama di semua klien).
6. **Arti "terdekat" untuk porsi terbuka:** apakah urut **paling awal** (yang paling cepat tiba) atau **paling mendesak**? Default usulan: urut waktu menaik (paling awal).

---

## 10. Mode Khatam Bersama — ditunda

Mode **Khatam Bersama tidak dicakup** di dokumen ini **untuk sekarang**. Alasannya:

- UI mode Bersama belum disusun ulang (tata letak "Tujuan hari ini" + "Progres bersama" masih rencana di guide lama kode belum mengunci bentuknya).
- Mengunci wire shape untuk UI yang belum final berisiko salah. Lebih baik ditunda sampai UI-nya dikerjakan, lalu ditambahkan ke sini.

**Dampak ke kontrak saat ini:**

- Field `mode` hanya bernilai `"estafet"`.
- Field `targetRange`, `bersamaToday`, `bersamaAggregate` **tidak** masuk kontrak ini.
- Server yang menerima `mode` selain `estafet` → `422 GROUP_MODE_UNSUPPORTED`.

Ketika mode Bersama dikerjakan nanti, tambahkan: field `targetRange` (khusus bersama), objek `bersamaToday` + `bersamaAggregate` di response detail, dan blok "Bersama hanya agregat" (tanpa daftar identitas penuntas).

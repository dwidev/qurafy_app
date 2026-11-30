# Fitur: Khatam Bareng (Khatam Group) — Wire Shape & Endpoint

**Status:** TARGET CONTRACT. Belum ada implementasi backend; dokumen ini **spesifikasi** untuk tim backend agar API yang dibangun cocok dengan UI Flutter yang sudah jalan.

**Cakupan dokumen ini: MODE ESTAFET SAJA.** Mode **Khatam Bersama belum disertakan** — UI-nya belum disusun ulang, jadi wire shape-nya sengaja ditunda. Lihat §10.

**Rujukan:**

- Aturan & peta layar: `docs/khatam-group-ui.md`.
- Konvensi global (header, envelope, `camelCase`, error): `docs/api-contract.md` §0.
- Model Dart sumber kebenaran (bentuk field): `lib/features/khatam_group/domain/entities/*.dart`. **Pengecualian:** posisi ayat dikirim sebagai objek `start`/`end` (§2.3.1) — belum ada di entity Dart, lihat catatan §6.
- Data contoh yang UI sudah konsumsi: `lib/features/khatam_group/presentation/cubit/group_dummy_data.dart`.

> **Catatan penting:** `docs/khatam-group-ui.md` masih memuat rencana lama. Yang **berlaku adalah kode sekarang**. Perbedaan yang perlu backend ketahui ada di §8 (Perbedaan dengan UI guide lama).

---

## 1. Ringkasan & prinsip

Satu pengguna **hanya mengikuti satu grup aktif** (bukan daftar banyak grup). UI tab "Bareng" menampilkan grup tunggal itu, atau keadaan kosong. Karena itu endpoint utama berbentuk **"grup milikku"** (`/me`), bukan daftar. Di bawah grup aktif, tab "Bareng" juga menampilkan **riwayat** grup yang sudah berakhir (§3.15/§3.16) — ini read-only dan tak mengubah "satu grup aktif".

**Aturan yang mengikat wire shape** (dari `khatam-group-ui.md` §2):

1. **Tanpa peringkat.** Jangan kirim field yang mengurutkan/membandingkan anggota — termasuk di analitik (§3.14) & riwayat (§3.15).
2. **Consent menentukan angka.** Anggota tanpa consent **tidak** dikirim angkanya — bukan `0`. Pakai `hasConsent` + `progressPercent` (nullable).
3. **Mode terkunci** setelah grup dibuat — tak ada endpoint ganti mode.
4. **Konten pribadi tak bocor** ke grup (refleksi, catatan tadabbur tidak ada di payload grup).
5. **`missed` netral** — tidak ada makna "gagal".
6. **Detail ringan, papan penuh terpisah.** `GET /groups/{id}` hanya kirim **potongan** (`relaySlots` terdekat + `openRelaySlots` + `openRelayCount`). Papan lengkap lewat endpoint **berpaginasi** §3.4.
7. **Analitik & riwayat read-only.** `GET .../analytics` (§3.14) dan `.../history` (§3.15/§3.16) tak pernah mengubah state grup. Angka turunan (mis. `totalVersesRead`, `surahsTouched`) dihitung klien dari data mentah.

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
| `isArchived`                | bool                   | tidak              | `true` = grup kosong setelah seluruh anggotanya keluar. Default `false`.                  |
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

| Field            | Tipe                                                 | Nullable | Catatan                                                                                                    |
| ---------------- | ---------------------------------------------------- | -------- | ---------------------------------------------------------------------------------------------------------- |
| `id`             | string                                               | tidak    |                                                                                                            |
| `dayNumber`      | int                                                  | tidak    | Nomor hari (mis. 2).                                                                                       |
| `date`           | string (ISO-8601 date)                               | tidak    | Tanggal porsi.                                                                                             |
| `timeRange`      | string                                               | tidak    | Slot jam, mis. `"05:00 – 14:00"`.                                                                          |
| `verseRange`     | string                                               | tidak    | Label siap tampil, mis. `"Al-Baqarah 21 – 141"`.                                                           |
| `start`          | object `VersePosition`                               | **ya**   | Posisi awal porsi (lihat §2.3.1). `null` bila data terstruktur tak tersedia — kartu jatuh ke `verseRange`. |
| `end`            | object `VersePosition`                               | ya       | Posisi akhir porsi. `null` mengikuti aturan `start`.                                                       |
| `verseCount`     | int                                                  | ya       | Jumlah ayat porsi.                                                                                         |
| `status`         | `"scheduled"` \| `"taken"` \| `"done"` \| `"missed"` | tidak    | `missed` netral.                                                                                           |
| `holderName`     | string                                               | **ya**   | Nama pemegang bila consent ada. `null` + `isHidden:false` = "Belum dipegang".                              |
| `isHidden`       | bool                                                 | tidak    | Pemegang ada tapi tanpa consent → UI tampil "Tersembunyi". Default `false`.                                |
| `isOpenForRelay` | bool                                                 | tidak    | Porsi terbuka untuk diambil → UI menampilkan tombol "Ambil". Default `false`. Lihat aturan di bawah.       |

> Papan **selalu urut waktu** (hari → jam). Klien tidak mengelompokkan per anggota; backend cukup kirim urut, atau klien urutkan.

#### 2.3.1 `VersePosition` (posisi surah/ayat)

Objek posisi yang dipakai `RelaySlot.start`/`.end` **dan** `MemberReading.start`/`.end` (§2.4.3). Tujuannya agar kartu bisa menampilkan nama surah Latin + Arab, halaman, juz, dan jumlah ayat **tanpa parsing** `verseRange`.

| Field             | Tipe   | Nullable | Catatan                                                                |
| ----------------- | ------ | -------- | ---------------------------------------------------------------------- |
| `surah`           | int    | tidak    | Nomor surah (1–114).                                                   |
| `verse`           | int    | tidak    | Nomor ayat dalam surah itu.                                            |
| `surahNameId`     | string | tidak    | Nama surah Latin, mis. `"Al-Baqarah"`.                                 |
| `surahNameArabic` | string | tidak    | Nama surah Arab, mis. `"البقرة"`. Ditampilkan RTL di tepi kanan baris. |
| `juz`             | int    | ya       | Juz yang memuat posisi ini.                                            |
| `page`            | int    | ya       | Halaman mushaf posisi ini.                                             |

> `start.surah != end.surah` menandai rentang **menyeberang surah** (mis. Al-Baqarah → Ali Imran); `start.surahNameId`/`end.surahNameId` masing-masing memakai nama surahnya sendiri.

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

**Setelah diambil:** porsi **langsung jadi milik pengambil** — `status: "taken"`, `holderName` = pengambil, `isOpenForRelay: false`. State papan & Detail diperbarui dari respons `take` **tanpa memuat ulang**; bila gilirannya jatuh hari ini/lewat tenggat, porsi langsung masuk "Giliranku". Lihat §3.6.

**Di UI:** di layar Detail, porsi terbuka dikirim terpisah sebagai `openRelaySlots` (§3.3) dan tampil di bilah **"Bagian terbuka"** — selalu terlihat selama ada porsi terbuka (apa pun keadaan giliran pengguna). Papan giliran penuh (semua hari) diambil dari endpoint berpaginasi §3.4.

<!-- Mode Bersama (BersamaToday / BersamaAggregate) sengaja belum didokumentasikan — lihat §10. -->

### 2.4 `GroupAnalytics` (payload analitik grup)

Sumber tunggal halaman **Analitik grup** (`group_analytics_page`). Satu objek membawa seluruh seksi layar: hero, grafik harian, sebaran porsi, ikhtisar bacaan, bacaan per anggota, dan kontribusi.

| Field                   | Tipe                       | Nullable           | Catatan                                                                                   |
| ----------------------- | -------------------------- | ------------------ | ----------------------------------------------------------------------------------------- |
| `progress`              | array `ProgressPoint`      | tidak (boleh `[]`) | Seri progres **kolektif** harian, urut menaik. Mis. 14–30 titik terakhir.                 |
| `slots`                 | `SlotBreakdown`            | tidak              | Sebaran status porsi saat ini (lihat §2.4.1).                                             |
| `contributions`         | array `MemberContribution` | tidak (boleh `[]`) | Kontribusi tiap anggota — **tanpa urutan berarti** (bukan peringkat).                     |
| `memberDetails`         | array `MemberDetail`       | tidak (boleh `[]`) | Rincian "siapa membaca apa" per anggota (lihat §2.4.3). Urut roster, **bukan** peringkat. |
| `currentStreak`         | int                        | tidak              | Rentetan hari ini berturut-turut ada ≥1 porsi tuntas.                                     |
| `longestStreak`         | int                        | tidak              | Rentetan terpanjang sepanjang riwayat grup.                                               |
| `averagePortionsPerDay` | number (1 desimal)         | tidak              | Rata-rata porsi tuntas per hari. `0` bila belum ada hari berjalan.                        |
| `rangeStart`            | string (ISO-8601 date)     | tidak              | Awal rentang yang dicakup `progress` (dipakai label hero).                                |
| `rangeEnd`              | string (ISO-8601 date)     | tidak              | Akhir rentang `progress`.                                                                 |

**Field turunan (jangan dikirim backend, dihitung klien):** `latestPercent` (titik terakhir), `deltaPercent` (akhir − awal), `totalVersesRead` (jumlah `versesRead` lintas `memberDetails`), `surahsTouched` (nomor surah unik dari `start.surah`/`end.surah` seluruh `readings`).

#### 2.4.1 `SlotBreakdown`

Angka-arahan, bukan penilaian. Total = jumlah kelimanya.

| Field       | Tipe | Catatan                                   |
| ----------- | ---- | ----------------------------------------- |
| `done`      | int  | Porsi tuntas.                             |
| `taken`     | int  | Porsi sudah diambil/dibaca.               |
| `scheduled` | int  | Porsi terjadwal (belum tiba waktunya).    |
| `missed`    | int  | Porsi terlewat — **netral**, bukan merah. |
| `open`      | int  | Porsi terbuka (belum ada pemegang, §2.3). |

> Rasio tiap bagian (`ratio`) dihitung klien dari total. Bila total `0`, seluruh rasio `0` (hindari bagi nol).

#### 2.4.2 `ProgressPoint`

| Field     | Tipe                   | Nullable | Catatan                             |
| --------- | ---------------------- | -------- | ----------------------------------- |
| `date`    | string (ISO-8601 date) | tidak    | Tanggal titik.                      |
| `percent` | int (0–100)            | tidak    | Progres **kolektif** grup hari itu. |

#### 2.4.3 `MemberDetail` & `MemberReading`

`MemberDetail` = kontribusi + daftar bacaan satu anggota. **Tunduk penuh pada consent** (§2.2): anggota `hasConsent:false` **wajib** membawa `readings: []` + seluruh angka `0`/`null` — tak satu pun rentang ayat boleh bocor.

| Field (MemberDetail) | Tipe                  | Nullable           | Catatan                                                                           |
| -------------------- | --------------------- | ------------------ | --------------------------------------------------------------------------------- |
| `member`             | `GroupMember`         | tidak              | Roster anggota (§2.2), sebanyak `memberCount` pada `Group`.                       |
| `readings`           | array `MemberReading` | tidak (boleh `[]`) | Bacaan yang dipegang anggota ini, **urut waktu**. Kosong bila `hasConsent:false`. |
| `portionsDone`       | int                   | tidak              | Jumlah porsi tuntas. `0` bila tanpa consent.                                      |
| `portionsTaken`      | int                   | tidak              | Jumlah porsi yang dipegang. `0` bila tanpa consent.                               |
| `versesRead`         | int                   | tidak              | Total ayat **tuntas** anggota ini. `0` bila tanpa consent.                        |

`MemberReading` — unit paling rinci: "apa yang dibaca siapa".

| Field (MemberReading) | Tipe                   | Nullable | Catatan                                                                                                  |
| --------------------- | ---------------------- | -------- | -------------------------------------------------------------------------------------------------------- |
| `id`                  | string                 | tidak    | ID porsi (sama dengan `RelaySlot.id` bila berasal dari papan).                                           |
| `verseRange`          | string                 | tidak    | Label siap tampil, mis. `"Al-Baqarah 41 – 60"`.                                                          |
| `start`               | object `VersePosition` | **ya**   | Posisi awal bacaan (§2.3.1) — membawa nomor surah, ayat, `surahNameId`, `surahNameArabic`, juz, halaman. |
| `end`                 | object `VersePosition` | ya       | Posisi akhir bacaan. Bila `start.surah != end.surah`, rentang menyeberang surah.                         |
| `verseCount`          | int                    | ya       | Jumlah ayat porsi.                                                                                       |
| `status`              | string                 | tidak    | `"done"` \| `"taken"` \| `"scheduled"` \| `"missed"` \| `"open"`. Terminologi sama dengan `RelaySlot`.   |
| `date`                | string (ISO-8601 date) | tidak    | Tanggal bacaan.                                                                                          |
| `timeRange`           | string                 | tidak    | Slot jam, mis. `"05:00 – 14:00"`. Boleh `""` bila tak ada slot.                                          |

> **Aturan mutlak:** sebelum mengirim `memberDetails`, backend **menyaring** bacaan milik pemegang tersembunyi (`isHidden:true` di papan) — bacaan itu tidak boleh muncul di `memberDetails` siapa pun. Aturan sama seperti `holderName` `null` pada `RelaySlot` (§2.3).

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

| Field           | Wajib | Catatan                                                                                                                                                                  |
| --------------- | ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `name`          | ya    | Tak boleh kosong/kosong-spasi.                                                                                                                                           |
| `mode`          | tidak | Kosong → server pakai `"estafet"`. Nilai lain → `422` (`bersama` menyusul — §10).                                                                                        |
| `targetDate`    | ya    | Harus > hari ini.                                                                                                                                                        |
| `timezone`      | tidak | **Nama IANA** zona rumah (mis. `Asia/Jakarta`), dari `FlutterTimezone` — bukan `WIB`/`GMT+7`. Kosong → server pakai `Asia/Jakarta`. Disimpan permanen sebagai zona grup. |
| `inviteUserIds` | tidak | Pengguna yang langsung diundang saat buat. Pembuat otomatis jadi host & anggota pertama.                                                                                 |

**Response `201`:** `data` = objek `Group` lengkap, dengan `isHost: true`, `isStarted: false`, `previewMembers` = pembuat + yang diundang.

> Setelah ini UI langsung masuk **ruang tunggu** (lobby): QR/kode undangan + daftar anggota, sampai host menekan Start. Lihat §3.5.

**Error:** `422 GROUP_NAME_REQUIRED` · `422 GROUP_MODE_UNSUPPORTED` (mode selain `estafet`) · `422 GROUP_TIMEZONE_INVALID` (`timezone` bukan IANA) · `422 GROUP_TARGET_DATE_INVALID`.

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
        "start": {
          "surah": 2,
          "verse": 41,
          "surahNameId": "Al-Baqarah",
          "surahNameArabic": "البقرة",
          "juz": 1,
          "page": 5
        },
        "end": {
          "surah": 2,
          "verse": 60,
          "surahNameId": "Al-Baqarah",
          "surahNameArabic": "البقرة",
          "juz": 1,
          "page": 7
        },
        "verseCount": 20,
        "status": "taken",
        "holderName": "Kamu",
        "isHidden": false,
        "isOpenForRelay": false
      }
    ],
    "openRelayCount": 7
  }
}
```

**Dua sumber porsi (mode Estafet):**

| Field            | Isi                                                                                                                                   | Dipakai layar Detail untuk                                                 |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| `relaySlots`     | **Potongan** giliran, urut kronologis: satu giliran pemanggil + giliran berikutnya milik siapa pun (total ~5). **Bukan** papan penuh. | Daftar **"Giliran berikutnya"** + angka "Giliran sisa".                    |
| `mySlot`         | `RelaySlot` tunggal — giliran pemanggil paling awal pada/setelah hari ini, atau `null` **(selalu hadir)**.                            | Kartu utama **"Giliranku"** — baca langsung, tanpa menyaring `relaySlots`. |
| `openRelayCount` | Angka **total** porsi terbuka (mis. `7`).                                                                                             | Badge jumlah di label "Bagian terbuka".                                    |

> **`mySlot` satu sumber dengan `relaySlots`.** Objeknya entri yang sama (bukan hitungan kedua), jadi aman dipakai sebagai kartu "Giliranku" tanpa duplikasi logika penyaringan di klien. Field tak pernah hilang dari JSON — `null` saat pemanggil tak punya giliran mendatang (termasuk saat lobby).

> **Bagian terbuka tidak dikirim di Detail.** Detail **tidak** punya field `openRelaySlots` — hanya `openRelayCount` (angka badge). Daftar "Bagian terbuka" dirender **100%** dari endpoint berpaginasi §3.4 (`?status=open&page=1`, lanjut `page=2, 3, …`, `page` 1-based); halaman pertama dimuat bersamaan saat Detail dibuka. Jangan mencampur cuplikan Detail dengan halaman §3.4 — urutan berbeda → item bisa terlewat/dobel. Tombol "Ambil" ada di tiap kartu bilah.
>
> **Papan giliran penuh** (semua hari/porsi) juga dari endpoint berpaginasi §3.4 (layar **Papan Giliran**). Ini menjaga response detail tetap ringan.

**Aturan payload (mode Estafet):**

| Field            | Grup berjalan (`isStarted:true`) | Ruang tunggu (`isStarted:false`)            |
| ---------------- | -------------------------------- | ------------------------------------------- |
| `relaySlots`     | potongan giliran (lihat di atas) | `[]`                                        |
| `mySlot`         | giliran pemanggil, atau `null`   | `null`                                      |
| `openRelayCount` | total terbuka (`0` bila tak ada) | `0`                                         |
| `members`        | daftar anggota                   | anggota yang sudah bergabung (roster lobby) |

> **Catatan klien:** bila porsi terbuka kebetulan ikut di potongan `relaySlots`, klien menyaringnya dari daftar "Giliran berikutnya" agar tidak dobel.

**Error:** `404 GROUP_NOT_FOUND` · `403 GROUP_NOT_MEMBER`.

---

### 3.4 Papan giliran penuh (Estafet, berpaginasi)

`GET /api/v1/khatam/groups/{groupId}/relay-slots?page=1&limit=20&status=all`

Dipakai layar **Papan Giliran** (`khatam_group_rotation_board_page`). Ini sumber **papan penuh** — detail grup hanya kirim potongan (§3.3).

**Query:**

| Param    | Default | Catatan                                                                                           |
| -------- | ------- | ------------------------------------------------------------------------------------------------- |
| `page`   | `1`     | Halaman (1-based).                                                                                |
| `limit`  | `20`    | Jumlah per halaman. Maks ditentukan backend (mis. 100).                                           |
| `status` | `all`   | Filter opsional: `scheduled` \| `taken` \| `done` \| `missed` \| `open` (porsi terbuka) \| `all`. |
| `date`   | —       | Opsional, `YYYY-MM-DD`, untuk lompat ke satu hari tertentu.                                       |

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

**Response `200`:** `data` = `RelaySlot` setelah diambil (`status: "taken"`, `holderName` = pemanggil, `isOpenForRelay: false`).

> Klien memperbarui state lokal dari respons `take` (ganti baris porsi di papan, pindahkan ke "Giliranku" bila gilirannya jatuh hari ini/lewat tenggat) **tanpa memuat ulang** daftar, lalu menampilkan snackbar netral _"Giliran diambil. Sekarang milikmu."_ Pada `409 RELAY_SLOT_ALREADY_TAKEN`, pemegang barunya tak diketahui, sehingga satu-satunya cara akurat adalah memuat ulang.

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
    "inviteLink": "https://qurafy.site/join/GRP-8FA2-31KD",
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

### 3.14 Analitik grup

`GET /api/v1/khatam/groups/{groupId}/analytics`

Dipakai layar **Analitik grup** (`group_analytics_page`) — dibuka dari Detail ("Perjalanan grup" → "Analitik grup") atau dari detail riwayat. Endpoint ini **read-only** dan **tidak** mengubah apa pun.

**Auth:** Bearer + anggota grup.

**Response `200`:** `data` = `GroupAnalytics` (§2.4).

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "progress": [
      { "date": "2026-09-05", "percent": 6 },
      { "date": "2026-09-06", "percent": 12 },
      { "date": "2026-10-06", "percent": 42 }
    ],
    "slots": {
      "done": 18,
      "taken": 2,
      "scheduled": 9,
      "missed": 3,
      "open": 2
    },
    "contributions": [
      {
        "member": {
          "id": "m-1",
          "name": "Kamu",
          "hasConsent": true,
          "...": "..."
        },
        "portionsDone": 5,
        "portionsTaken": 6
      }
    ],
    "memberDetails": [
      {
        "member": {
          "id": "m-1",
          "name": "Kamu",
          "hasConsent": true,
          "...": "..."
        },
        "portionsDone": 5,
        "portionsTaken": 6,
        "versesRead": 100,
        "readings": [
          {
            "id": "slot-3",
            "verseRange": "Al-Baqarah 41 – 60",
            "start": {
              "surah": 2,
              "verse": 41,
              "surahNameId": "Al-Baqarah",
              "surahNameArabic": "البقرة",
              "juz": 1,
              "page": 5
            },
            "end": {
              "surah": 2,
              "verse": 60,
              "surahNameId": "Al-Baqarah",
              "surahNameArabic": "البقرة",
              "juz": 1,
              "page": 7
            },
            "verseCount": 20,
            "status": "taken",
            "date": "2026-10-06",
            "timeRange": "05:00 – 14:00"
          }
        ]
      },
      {
        "member": {
          "id": "m-4",
          "name": "Nadia",
          "hasConsent": false,
          "...": "..."
        },
        "portionsDone": 0,
        "portionsTaken": 0,
        "versesRead": 0,
        "readings": []
      }
    ],
    "currentStreak": 6,
    "longestStreak": 11,
    "averagePortionsPerDay": 1.4,
    "rangeStart": "2026-09-05",
    "rangeEnd": "2026-10-06"
  }
}
```

**Kapan `memberDetails` / `contributions` "kaya" vs "kosong"?**

- Anggota **ber-consent** → `readings` berisi porsi yang benar-benar dipegangnya (minimal 1; biasanya beberapa), angka `portionsDone`/`portionsTaken`/`versesRead` terisi. UI **tidak** menampilkan kartu kosong.
- Anggota **tanpa consent** → `readings: []` + angka `0`. UI menampilkan ikon mata + "Progres disembunyikan", bukan angka.
- **Pemegang tersembunyi** (`isHidden:true` pada papan) → bacaan itu **tidak** muncul di `memberDetails` siapa pun.

**Error:** `403 GROUP_NOT_MEMBER` · `404 GROUP_NOT_FOUND`.

---

### 3.15 Riwayat grup (daftar)

`GET /api/v1/khatam/groups/history`

Dipimpin oleh tab **"Bareng"** (`khatam_group_home_page`): daftar grup yang pernah/p sedang diikuti pemanggil **selain** grup aktif (`GET /groups/me`, §3.1). Tiap barisnya cukup untuk kartu riwayat: nama, status, progres, jumlah anggota.

**Auth:** Bearer.

**Response `200`:** `data` = array `GroupArchiveSummary`, urut **paling baru dulu**.

```json
{
  "code": "200",
  "message": "success",
  "data": [
    {
      "group": {
        "id": "grp-ramadhan-2025",
        "name": "Khatam Ramadhan 2025",
        "mode": "estafet",
        "targetDate": "2025-04-10",
        "memberCount": 6,
        "collectiveProgressPercent": 100,
        "isArchived": true,
        "isHost": true,
        "isStarted": true,
        "previewMembers": [
          { "id": "m-1", "name": "Kamu", "hasConsent": true, "...": "..." }
        ]
      },
      "status": "completed",
      "portionsDone": 30,
      "portionsTotal": 30,
      "memberCount": 6
    }
  ]
}
```

| Field (GroupArchiveSummary) | Tipe    | Nullable | Catatan                                                                               |
| --------------------------- | ------- | -------- | ------------------------------------------------------------------------------------- |
| `group`                     | `Group` | tidak    | Bentuk sama seperti §2.1. `previewMembers` dipakai tumpukan avatar di kartu.          |
| `status`                    | string  | tidak    | `"active"` \| `"completed"` \| `"left"` \| `"archived"` (label UI §5.1).              |
| `portionsDone`              | int     | tidak    | Porsi tuntas saat grup berakhir.                                                      |
| `portionsTotal`             | int     | tidak    | Total porsi grup. Klien menandai "tuntas penuh" bila `portionsDone >= portionsTotal`. |
| `memberCount`               | int     | tidak    | Jumlah anggota yang pernah ikut.                                                      |

> `status` bukan penilaian: `"left"` = pemanggil keluar sebelum tuntas; `"archived"` = grup kosong setelah seluruh anggotanya keluar. Tak ada urutan "rajin/malas" yang dikirim.

**Error:** — (boleh `200` dengan `[]` bila belum ada riwayat).

---

### 3.16 Detail riwayat grup

`GET /api/v1/khatam/groups/history/{groupId}`

Dipakai layar **Detail riwayat** (`group_history_detail_page`): tutup cerita satu grup yang sudah berakhir — nama, label status, progres akhir, aksi "Lihat analitik grup", dan daftar anggota yang ikut. **Read-only.**

**Auth:** Bearer.

**Response `200`:** `data` = objek gabungan `{ group, members, summary }`:

- `group` → `Group` (§2.1).
- `members` → array `GroupMember` (§2.2) — daftar **lengkap** anggota yang ikut (bukan `previewMembers`).
- `summary` → `GroupArchiveSummary` (§3.15) untuk grup ini.

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "group": {
      "id": "grp-ramadhan-2025",
      "name": "Khatam Ramadhan 2025",
      "...": "..."
    },
    "members": [
      {
        "id": "m-1",
        "name": "Kamu",
        "isHost": true,
        "isMe": true,
        "hasConsent": true,
        "progressPercent": 100
      }
    ],
    "summary": {
      "status": "completed",
      "portionsDone": 30,
      "portionsTotal": 30,
      "memberCount": 6
    }
  }
}
```

> Tombol **"Lihat analitik grup"** di layar ini memanggil §3.14 dengan `group_id` yang sama. Jadi riwayat cukup mengirim identitas + ringkasan; analitiknya tidak diduplikasi di sini.

**Error:** `404 GROUP_NOT_FOUND` · `403 NOT_GROUP_PARTICIPANT` (grup ini bukan milik riwayat pemanggil).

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
| `NOT_GROUP_PARTICIPANT`     | 403  | Grup yang diminta bukan bagian dari riwayat pemanggil. |
| `PAUSE_QUOTA_EXCEEDED`      | 422  | Gabung dengan `pause` melebihi kuota jeda.             |

Format envelope error mengikuti `api-contract.md` §0.

---

## 5. Pemetaan layar → endpoint

| Layar (kode)                                             | Endpoint utama                                                                                                                                                |
| -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Daftar "Bareng" (`khatam_group_home_page`)               | `GET /groups/me`, `GET /groups/history` (seksi riwayat)                                                                                                       |
| Buat grup (`create_group_page`)                          | `POST /groups`, `GET /groups/user-search`                                                                                                                     |
| Ruang tunggu host (`GroupLobbyView`)                     | payload dari `GET /groups/{id}`, `POST /groups/{id}/start`                                                                                                    |
| Detail grup (`group_detail_view`)                        | `GET /groups/{id}` (`relaySlots` + `mySlot` + `openRelayCount`), `GET /groups/{id}/relay-slots?status=open` (bilah terbuka), `POST .../relay-slots/{id}/take` |
| Papan giliran penuh (`khatam_group_rotation_board_page`) | `GET /groups/{id}/relay-slots?page=&limit=` (berpaginasi), `POST .../take`                                                                                    |
| Kelola undangan (`khatam_group_manage_invite_page`)      | `GET /groups/{id}/invite`, `POST .../close`, `POST .../reopen`                                                                                                |
| Privasi (`khatam_group_privacy_page`)                    | `PUT /groups/{id}/privacy`                                                                                                                                    |
| Pengaturan grup (`khatam_group_settings_page`)           | `PATCH /groups/{id}`                                                                                                                                          |
| Keluar grup (gerbang di Detail)                          | `DELETE /groups/{id}/membership`                                                                                                                              |
| Pulihkan grup arsip                                      | `POST /groups/{id}/restore`                                                                                                                                   |
| Gabung via QR/kode (`scan_qr_page`)                      | `POST /groups/join`                                                                                                                                           |
| **Analitik grup** (`group_analytics_page`)               | `GET /groups/{id}/analytics` (§3.14)                                                                                                                          |
| **Riwayat grup** (`group_history_page`)                  | `GET /groups/history` (§3.15)                                                                                                                                 |
| **Detail riwayat** (`group_history_detail_page`)         | `GET /groups/history/{id}` (§3.16), lalu `GET /groups/{id}/analytics` untuk tombol "Lihat analitik grup"                                                      |

### 5.1 Label status riwayat

`GroupArchiveSummary.status` (§3.15) → teks kartu di UI:

| Nilai       | Label UI     | Arti                                           |
| ----------- | ------------ | ---------------------------------------------- |
| `active`    | "Aktif"      | Masih diikuti — pengguna belum keluar/tuntas.  |
| `completed` | "Tuntas"     | Khatam tuntas.                                 |
| `left`      | "Keluar"     | Pengguna keluar sebelum tuntas.                |
| `archived`  | "Diarsipkan" | Grup kosong setelah seluruh anggotanya keluar. |

---

## 6. Catatan implementasi klien (yang sudah ada)

- **Cubit lokal** (`GroupDetailCubit`, `MyGroupCubit`) saat ini membaca `GroupDummyData`. Ketika API siap, ganti pemanggilan dummy dengan use case/repository — tanda tangan model sudah disiapkan agar **wire shape = model Dart 1:1**.
- **Posisi ayat: `start`/`end` object (perubahan kontrak).** Di dokumen ini, posisi surah/ayat dikirim sebagai objek `start`/`end` (`VersePosition`, §2.3.1) — membawa `surah`, `verse`, `surahNameId`, `surahNameArabic`, `juz`, `page`. **Entity Dart lama masih memakai field datar** (`startSurah`, `startVerse`, `endSurah`, `endVerse`, `startPage`, `endPage`, `startJuz`) di `khatam_relay_slot.dart` & `khatam_group_analytics.dart`. Saat menyambung API, klien perlu **menambah `VersePosition` + mapper** (dari `start`/`end` ke field datar, atau migrasi model ke object). Backend **mengirim bentuk `start`/`end`** sesuai dokumen ini, apa pun bentuk internal klien.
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
- [ ] "Bagian terbuka": `isOpenForRelay: true` hanya saat porsi **belum ada pemegang**; ambil → langsung `taken` milik pengambil & atomik.
- [ ] Stop undangan **tidak** mengubah `isStarted` (grup tetap jalan).
- [ ] `GET /groups/{id}/analytics` mengembalikan `GroupAnalytics` lengkap (§2.4): `progress` urut menaik, `slots` jumlahkan benar, `rangeStart`/`rangeEnd` konsisten.
- [ ] Analitik: anggota tanpa consent → `readings: []` + `portionsDone`/`portionsTaken`/`versesRead` = `0` (bukan angka karangan).
- [ ] Analitik: bacaan milik **pemegang tersembunyi** tidak muncul di `memberDetails` siapa pun.
- [ ] Analitik: anggota ber-consent yang punya porsi **selalu** punya `readings` ≥ 1 (kartu "bacaan per anggota" tak kosong).
- [ ] `GET /groups/history` mengembalikan array `GroupArchiveSummary` urut terbaru dulu; boleh `[]`.
- [ ] `GET /groups/history/{id}` mengirim `{ group, members, summary }`; `members` = daftar **lengkap** (bukan `previewMembers`).
- [ ] Posisi ayat (`RelaySlot` & `MemberReading`) dikirim sebagai objek `start`/`end` dengan `surah`, `verse`, `surahNameId`, `surahNameArabic`, `juz`, `page` — bukan field datar (§2.3.1).
- [ ] Tak ada field yang mengurutkan/memeringkat anggota (berlaku juga di analytics & riwayat).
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
| Posisi ayat (surah/juz/halaman)           | Field datar satu per satu   | Dikirim sebagai objek `start`/`end` (`VersePosition`, §2.3.1) + `surahNameId`/`surahNameArabic`. Entity Dart lama masih field datar (lihat §6).                      |
| Analitik & riwayat grup                   | —                           | Layar baru: `GET /groups/{id}/analytics`, `GET /groups/history`, `GET /groups/history/{id}` (§3.14–§3.16).                                                           |
| Mode Bersama                              | Sudah dirancang penuh       | **Belum dicakup** — endpoint `bersamaToday`/`bersamaAggregate` sengaja ditunda sampai UI-nya disusun ulang (§10).                                                    |

---

## 9. Yang belum diputuskan (perlu konfirmasi produk)

1. **Masa berlaku undangan:** guide lama `startDate + 7 hari`; kode sekarang hanya punya flag `isClosed`. Finalkan aturan (`validUntil` mana yang benar?).
2. **Kapasitas grup:** guide Pro menyebut maks 50 (termasuk host). Konfirmasi apakah Free/Pro beda.
3. **Rekalkulasi porsi** saat anggota baru bergabung (Estafet): apakah server menghitung ulang, dan apakah ada penanda response.
4. **Timezone:** apakah pembagian hari/slot memakai `X-Timezone` pemanggil atau timezone grup (disimpan saat buat).
5. **Ukuran potongan Detail:** `openRelaySlots` = 5 dan `relaySlots` ~4 giliran terdekat masih usulan — finalkan angkanya (boleh backend kirim konstanta yang sama di semua klien).
6. **Arti "terdekat" untuk porsi terbuka:** apakah urut **paling awal** (yang paling cepat tiba) atau **paling mendesak**? Default usulan: urut waktu menaik (paling awal).
7. **Riwayat berpaginasi?** `GET /groups/history` (§3.15) saat ini diusulkan array datar (satu pengguna biasanya sedikit grup). Bila bisa puluhan, perlu `page`/`limit` + envelope `pagination` seperti §3.4.
8. **Jendela analitik:** berapa banyak titik `progress` yang dikirim (`rangeStart`–`rangeEnd`)? Usulan 30 titik terakhir. Konfirmasi apakah backend memotong atau mengirim seluruh riwayat grup.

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

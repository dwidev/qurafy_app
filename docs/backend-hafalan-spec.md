# Backend Spec — Hafalan (Hifz / Mode Hafalan)

**Status:** usulan, belum disepakati. Dokumen ini adalah rujukan tunggal untuk
bagian backend dari fitur **hafalan** (siklus rencana → jadwal harian → tandai
selesai → riwayat). Fitur **muraja'ah** ada di dokumen terpisah:
`docs/backend-murajaah-spec.md`. Koreksi suara (uji tilawah / ASR) **tidak**
dibahas di sini — lihat `docs/hifz-memorization.md`.

**Terkait:** `docs/api-contract.md` §0 (envelope, header, error), §2 (konten
Qur'an, tidak perlu endpoint baru), §3.1 (`ReadingPosition` — tidak dipakai
hafalan, lihat §3), `docs/prd-mvp.md`, `docs/hifz-memorization.md`.

Rujukan kode mobile (flow aktual): `lib/features/hifz/` —
`hifz_empty_page.dart`, `hifz_goal_page.dart`, `hifz_home_page.dart`,
`hifz_session_page.dart`, `domain/hifz_schedule.dart`, `presentation/hifz_demo_data.dart`.

---

## 1. Ringkasan

Alur hafalan di mobile:

```
/hifz            → kosong (belum ada rencana) ATAU riwayat (surah dihafal + riwayat)
/hifz/goal       → pilih 1 surah + tempo (7/30/60/90 hari) + toggle muraja'ah
/hifz/plan       → dashboard rencana aktif: hero progres, 2 task hari ini, heatmap, timeline
/hifz/session    → muraja'ah (awal) → hafalan baru (Dengar→Ikuti→Uji→Rekam) → muraja'ah final → tandai selesai
```

Mobile saat ini memakai **data dummy** (`hifz_demo_data.dart`) tanpa jaringan.
Dokumen ini menetapkan API yang harus disediakan backend supaya mobile bisa
berpindah dari dummy ke data nyata **tanpa mengubah alur UI**.

Prinsip desain (konsisten dengan PRD Khatam):

- **1 user = 1 rencana hafalan `active` pada satu waktu** — status `completed`/`cancelled` baru boleh membuat rencana baru.
- **1 rencana = 1 surah** (mobile hanya memilih satu surah lewat `QfSurahInlinePicker`, bukan rentang antar-surah). Rentang ayat per hari dihitung dari `startAyah..endAyah` di dalam surah itu.
- **Backend = source of truth** untuk status progres. Flutter tidak menyimpan status selesai secara optimis tanpa konfirmasi API (AGENTS.md §2.5 / §4.5).

| Hal | Nilai |
| --- | --- |
| Base path | `/api/v1/hifz` |
| Auth | API Security Headers + Bearer Token (semua endpoint) |
| Naming | `camelCase`, envelope `{code, message, data}` |
| Sumber kebenaran | Server; klien hanya menampilkan |

---

## 2. Perbedaan dengan model Khatam (penting)

Hafalan **bukan** Khatam dan tidak menumpang tabel/endpoint Khatam
(AGENTS.md §8). Perbedaan yang menentukannya:

| Aspek | Khatam | Hafalan |
| --- | --- | --- |
| Rencana aktif | 1 per user | 1 per user |
| Unit target | `ReadingPosition` (surah+ayat, lintas surah) | **1 surah + rentang ayat** |
| Jadwal | `plan_schedules` per tanggal kalender | `hifz_days` per `dayNumber` (hari rencana) |
| Status harian | `completed`/`missed` | `completed`/`pending` |
| Progres | halaman/ayat khatam | ayat hafalan dalam satu surah |

Nilai surah (nama, terjemahan, jumlah ayat) **tidak** perlu dikirim backend —
mobile sudah punya `quranSurahs` lokal (`core/data/quran_data.dart`) dan
`GET /api/v1/quran/metadata`. Backend cukup mengirim `surahNumber`.

---

## 3. Skema Database

### 3.1 `hifz_plans`

```sql
CREATE TABLE hifz_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    surah_number INTEGER NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
    name TEXT NOT NULL,
    target_days INTEGER NOT NULL CHECK (target_days > 0),
    murajaah_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    status TEXT NOT NULL DEFAULT 'active'
        CHECK (status IN ('active','completed','cancelled')),
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Hanya satu rencana active per user.
CREATE UNIQUE INDEX uq_hifz_plans_active
    ON hifz_plans (user_id) WHERE status = 'active';
```

### 3.2 `hifz_days`

Satu baris = satu hari rencana, berisi rentang ayat baru yang dihafal hari itu.

```sql
CREATE TABLE hifz_days (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID NOT NULL REFERENCES hifz_plans(id) ON DELETE CASCADE,
    day_number INTEGER NOT NULL,
    start_ayah INTEGER NOT NULL,
    end_ayah INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending','completed')),
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (plan_id, day_number)
);

CREATE INDEX idx_hifz_days_plan_id ON hifz_days(plan_id);
```

> **Catatan:** muraja'ah **tidak** jadi kolom terpisah di `hifz_days`. Sesi
> hafalan menutup hari dengan urutan tetap: muraja'ah awal → hafalan baru →
> muraja'ah final → tandai selesai. Satu endpoint "tandai selesai" sudah
> menandakan keduanya selesai. Pelacakan muraja'ah jangka panjang (mastery,
> antrean due) ada di `docs/backend-murajaah-spec.md`.

---

## 4. Algoritma pembagian jadwal (WAJIB identik dengan mobile)

Algoritma ini harus **persis sama** dengan `buildHifzSchedule` di
`lib/features/hifz/domain/hifz_schedule.dart`, supaya preview di `/hifz/goal`
(mobile, dihitung lokal) tidak berbeda dengan jadwal nyata (backend).

Diberikan `totalVerses` (jumlah ayat surah) dan `targetDays`:

1. `ayatPerDay = ceil(totalVerses / targetDays)`.
2. Iterasi `start = 1` selama `start <= totalVerses`:
   - `end = min(start + ayatPerDay - 1, totalVerses)`.
   - Buat hari baru: `dayNumber` berurutan mulai 1, `startAyah = start`, `endAyah = end`.
   - `start = end + 1`.
3. Bila `totalVerses < targetDays`, hasilnya **lebih sedikit hari** dari
   `targetDays` (mis. surah 7 ayat dengan tempo 30 hari → 7 hari, tanpa hari
   kosong). Ini hasil yang benar, bukan error. Mobile menampilkan notis
   "Jadwal dipadatkan" saat ini terjadi.

**Contoh:** Al-Mulk (30 ayat), tempo 30 → `ayatPerDay = 1`, 30 hari, tiap hari
1 ayat. An-Naba (40 ayat), tempo 30 → `ayatPerDay = 2`, 20 hari, hari terakhir
1 ayat.

> Perhitungan `ceil` dan pemadatan ini **harus** diuji unit di backend dengan
> kasus: `totalVerses < targetDays`, `totalVerses == targetDays`,
> `totalVerses > targetDays` (sisa), dan `targetDays = 1`.

---

## 5. API Contract

### 5.1 `GET /api/v1/hifz` — Overview layar `/hifz`

Dipakai `HifzEmptyPage` untuk memutuskan tampilan kosong vs riwayat.

- **Auth:** API Security Headers + Bearer Token.

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "hasActivePlan": false,
    "memorizedSurahs": [
      {
        "surahNumber": 67,
        "memorizedVerses": 30,
        "mastery": "hafal",
        "lastReviewedAt": "2026-11-10T04:00:00Z"
      },
      {
        "surahNumber": 78,
        "memorizedVerses": 40,
        "mastery": "murajaah",
        "lastReviewedAt": "2026-10-30T04:00:00Z"
      }
    ],
    "history": [
      {
        "id": "d8f9a0b1-1234-5678-90ab-cdef12345678",
        "name": "Al-Mulk",
        "verses": 30,
        "completedAt": "2026-11-12T00:00:00Z"
      }
    ],
    "summary": {
      "surahCount": 2,
      "totalVerses": 70
    }
  }
}
```

- `memorizedSurahs[]` = surah yang sudah dihafal (dari rencana selesai), dengan
  `mastery` (`hafal`/`murajaah`) dan `lastReviewedAt` dihitung backend —
  lihat `docs/backend-murajaah-spec.md`.
- `history[]` = daftar rencana yang sudah `completed` (diurut `completedAt` desc).
- `summary` = agregat untuk hero "ada riwayat".
- `hasActivePlan == true` → mobile langsung render dashboard (route `/hifz/plan`).

### 5.2 `POST /api/v1/hifz/plans` — Buat rencana

- **Auth:** API Security Headers + Bearer Token.
- **Rules:** `409` bila sudah ada rencana `active`. Menghitung `hifz_days`
  sekaligus dalam satu transaksi.

**Request Body:**

```json
{
  "surahNumber": 67,
  "targetDays": 30,
  "murajaahEnabled": true
}
```

`name` diisi backend dari metadata surah (mis. `"Al-Mulk"`); klien tidak perlu
mengirim nama.

**Response `201 Created`:**

```json
{
  "code": "201",
  "message": "success",
  "data": {
    "plan": {
      "id": "e0f1a2b3-1234-5678-90ab-cdef12345678",
      "surahNumber": 67,
      "name": "Al-Mulk",
      "targetDays": 30,
      "murajaahEnabled": true,
      "status": "active",
      "startedAt": "2026-11-21T00:00:00Z",
      "totalVerses": 30,
      "ayatPerDay": 1
    },
    "days": [
      { "dayNumber": 1, "startAyah": 1, "endAyah": 1, "status": "pending" },
      { "dayNumber": 2, "startAyah": 2, "endAyah": 2, "status": "pending" }
    ]
  }
}
```

### 5.3 `GET /api/v1/hifz/plans/active` — Dashboard `/hifz/plan`

Dipakai `HifzHomePage`. Mengembalikan semua yang dibutuhkan hero, dua task
hari ini, heatmap, dan timeline.

- **Auth:** API Security Headers + Bearer Token.
- `404` bila tidak ada rencana `active`.

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "plan": {
      "id": "e0f1a2b3-1234-5678-90ab-cdef12345678",
      "surahNumber": 67,
      "name": "Al-Mulk",
      "targetDays": 30,
      "murajaahEnabled": true,
      "status": "active",
      "startedAt": "2026-11-16T00:00:00Z",
      "currentDay": 6,
      "memorizedVerses": 5,
      "totalVerses": 30,
      "ayatPerDay": 1,
      "progress": 0.1667
    },
    "today": {
      "dayNumber": 6,
      "startAyah": 6,
      "endAyah": 6,
      "status": "pending",
      "murajaahRange": { "startAyah": 1, "endAyah": 5 }
    },
    "heatmap": [
      { "date": "2026-11-16", "status": "completed", "dayNumber": 1, "isToday": false },
      { "date": "2026-11-17", "status": "completed", "dayNumber": 2, "isToday": false },
      { "date": "2026-11-20", "status": "missed", "dayNumber": null, "isToday": false },
      { "date": "2026-11-21", "status": "upcoming", "dayNumber": 6, "isToday": true }
    ],
    "days": [
      { "dayNumber": 1, "startAyah": 1, "endAyah": 1, "status": "completed", "isToday": false },
      { "dayNumber": 6, "startAyah": 6, "endAyah": 6, "status": "pending", "isToday": true },
      { "dayNumber": 7, "startAyah": 7, "endAyah": 7, "status": "pending", "isToday": false }
    ],
    "streakDays": 2
  }
}
```

**Aturan field:**

- `currentDay` = `dayNumber` terkecil yang `status = pending` (hari yang sedang
  dikerjakan). Bila semua selesai → plan `completed`.
- `memorizedVerses` = `currentDay.startAyah - 1` (ayat sebelum hari ini).
- `progress` = `memorizedVerses / totalVerses` (0..1, server hitung).
- `today.murajaahRange` = `1..(today.startAyah - 1)`; kosong (`null`) bila hari
  pertama (`startAyah == 1`).
- `heatmap[]` = **14 hari kalender terakhir** (bukan `dayNumber`), urut tanggal
  naik. `status` ∈ `completed` (ada hari hafalan tuntas tanggal itu), `missed`
  (hari rencana lewat tanpa selesai), `upcoming` (hari belum tuntas / hari ini),
  `paused` (bila ada jeda — opsional MVP). `dayNumber` = `hifz_days.day_number`
  bila tanggal itu adalah hari rencana, `null` bila bukan (mis. hari libur
  rencana yang terlewat). Mobile memakai `date` + `status` untuk
  `QfConsistencyHeatmap`.
- `days[]` = jadwal penuh **atau** minimal 7 hari ke depan dari `currentDay`
  (untuk timeline). Disarankan kirim seluruhnya bila `targetDays` kecil (≤ 60);
  paginasi tidak perlu untuk MVP.
- `streakDays` = hari kalender beruntun `completed` sampai hari ini (dipakai
  badge streak; server hitung, bukan klien).

### 5.4 `POST /api/v1/hifz/plans/:planId/days/:dayNumber/complete` — Tandai hari selesai

Dipakai di akhir `HifzSessionPage` (`_markHafalanDone`, setelah muraja'ah
final). Idempoten: memanggil ulang untuk hari yang sudah `completed` → `200`
tanpa perubahan.

- **Auth:** API Security Headers + Bearer Token.

**Request Body:** (kosong, atau `{}`)

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "plan": {
      "id": "e0f1a2b3-1234-5678-90ab-cdef12345678",
      "currentDay": 7,
      "memorizedVerses": 6,
      "totalVerses": 30,
      "progress": 0.2,
      "status": "active"
    },
    "completedDay": {
      "dayNumber": 6,
      "completedAt": "2026-11-21T05:30:00Z"
    }
  }
}
```

Bila `dayNumber` yang diselesaikan adalah hari terakhir, `plan.status` menjadi
`completed` dan `plan.completedAt` terisi. Riwayat (`history[]` di §5.1) lalu
memuat rencana ini.

### 5.5 `PATCH /api/v1/hifz/plans/:planId` — Ubah / batalkan

- **Auth:** API Security Headers + Bearer Token.

**Request Body** (semua opsional):

```json
{
  "targetDays": 60,
  "murajaahEnabled": false
}
```

- Mengubah `targetDays` **membangun ulang** `hifz_days` dari awal, tanpa
  menghapus riwayat `completed` yang sudah ada di hari-hari yang tetap relevan
  (spirit: regenerasi tidak menghapus riwayat — lihat PRD §7.4). Keputusan
  detail regenerasi di §8.
- Membatalkan rencana: `PATCH` dengan `{ "status": "cancelled" }`, atau endpoint
  khusus `POST /api/v1/hifz/plans/:planId/cancel` (pilih salah satu — lihat §8).

### 5.6 `GET /api/v1/hifz/plans` — Daftar & riwayat

- **Auth:** API Security Headers + Bearer Token.
- Opsional query `status=completed|cancelled` untuk riwayat. Default: semua.
- **Paginated** (envelope `pagination` sesuai §0).

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": [
    {
      "id": "e0f1a2b3-1234-5678-90ab-cdef12345678",
      "surahNumber": 67,
      "name": "Al-Mulk",
      "targetDays": 30,
      "status": "completed",
      "startedAt": "2026-10-13T00:00:00Z",
      "completedAt": "2026-11-12T00:00:00Z",
      "verses": 30
    }
  ],
  "pagination": { "page": 1, "limit": 20, "totalItems": 1, "totalPages": 1, "hasNextPage": false }
}
```

---

## 6. Error tambahan

| HTTP | Code | Kapan |
| --- | --- | --- |
| `409` | `HIFZ_PLAN_ALREADY_ACTIVE` | `POST /plans` saat sudah ada rencana `active` |
| `404` | `HIFZ_PLAN_NOT_FOUND` | `:planId` tidak ada / bukan milik pemanggil |
| `404` | `HIFZ_ACTIVE_PLAN_NOT_FOUND` | `GET /plans/active` tanpa rencana active |
| `409` | `HIFZ_PLAN_NOT_ACTIVE` | aksi pada rencana `completed`/`cancelled` |
| `422` | `HIFZ_INVALID_SURAH` | `surahNumber` di luar 1–114 |
| `422` | `HIFZ_INVALID_TARGET_DAYS` | `targetDays <= 0` |
| `422` | `HIFZ_DAY_OUT_OF_RANGE` | `dayNumber` tidak ada / bukan hari yang sedang berjalan |
| `422` | `HIFZ_DAY_ALREADY_COMPLETED` | (opsional, hanya bila strict) menandai hari yang sudah selesai |

Kode error didaftarkan juga di `docs/api-contract.md` §10 saat kontrak final.

---

## 7. Mapping layar → endpoint

| Layar mobile | File | Endpoint utama |
| --- | --- | --- |
| Empty / riwayat (`/hifz`) | `hifz_empty_page.dart` | `GET /api/v1/hifz` |
| Buat rencana (`/hifz/goal`) | `hifz_goal_page.dart` | `POST /api/v1/hifz/plans` |
| Dashboard (`/hifz/plan`) | `hifz_home_page.dart` | `GET /api/v1/hifz/plans/active` |
| Sesi (`/hifz/session`) | `hifz_session_page.dart` | mushaf/audio eksisting + `POST .../days/:dayNumber/complete` |
| Ubah rencana | `hifz_home_page.dart` (sliders) | `PATCH /api/v1/hifz/plans/:planId` |

> Mushaf (teks per halaman), audio murottal, dan daftar surah **tidak butuh
> endpoint baru** — sudah ada di `GET /api/v1/quran/*` (§2 api-contract).

---

## 8. Keputusan yang butuh konfirmasi

1. **Regenerasi jadwal saat ubah `targetDays`**: hapus + bangun ulang semua
   `hifz_days` (sederhana), atau pertahankan status `completed` untuk ayat yang
   sudah dihafal (lebih rumit tapi tidak kehilangan progres)? Rekomendasi MVP:
   regenerasi penuh + `completed` dimulai dari hari 1 secara maju hingga
   `memorizedVerses` lama tertutup.
2. **Batalkan rencana**: `PATCH {status:"cancelled"}` vs endpoint khusus
   `POST .../cancel`? (Khatam memakai `POST .../cancel` — disarankan ikut pola itu.)
3. **Heatmap `missed`**: apakah perlu status `missed` di hafalan (mobile saat
   ini cuma `completed`/`upcoming`)? `QfConsistencyHeatmap` sudah mendukung
   `missed`; backend tinggal menurunkannya dari hari kalender lewat tanpa
   selesai.
4. **`days[]` penuh vs 7 hari**: kirim seluruh jadwal atau hanya jendela 7 hari
   untuk timeline?

---

## 9. Definition of Done (backend)

- [ ] Migrasi `hifz_plans` + `hifz_days` (unique partial index active).
- [ ] Unit test algoritma §4 (ceil, pemadatan, sisa hari terakhir).
- [ ] `POST /plans` menolak `409` saat ada rencana active, membuat `hifz_days` atomik.
- [ ] `GET /plans/active` mengembalikan `progress`, `memorizedVerses`, `today`,
      `heatmap` (14 hari kalender), `streakDays` sesuai §5.3.
- [ ] `POST .../days/:dayNumber/complete` idempoten + menutup plan di hari terakhir.
- [ ] `GET /hifz` mengembalikan `memorizedSurahs` + `history` + `summary` sesuai §5.1.
- [ ] Kode error §6 terdaftar di `api-contract.md` §10.

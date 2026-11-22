# Backend Spec — Muraja'ah (Review Hafalan) + Koreksi Suara (MVP)

**Status:** usulan, belum disepakati. Dokumen ini adalah rujukan tunggal untuk
bagian backend dari fitur **muraja'ah** (review hafalan), termasuk **koreksi
suara** mode MVP. Siklus rencana/jadwal hafalan ada di dokumen terpisah:
`docs/backend-hafalan-spec.md`.

**Terkait:** `docs/api-contract.md` §0 (envelope, header, error), §2 (mushaf/
audio/`words[]` — dipakai ulang), `docs/backend-hafalan-spec.md` §3 & §5.3,
`docs/hifz-memorization.md` §2 & §4 (analisis ASR & bentuk hasil per-kata —
endpoint kanoniknya kini di §5.3 dokumen ini), `docs/audio.md` (format `words[]`).

Rujukan kode mobile: `lib/features/hifz/presentation/widgets/hifz_murajaah_view.dart`,
`pages/hifz_murajaah_page.dart`, `pages/hifz_recite_page.dart`,
`presentation/recording/hifz_recitation_recorder.dart`,
`hifz_demo_data.dart` (`HifzMastery`, `HifzWordStatus`).

---

## 1. Ringkasan

Muraja'ah di mobile punya **tiga kepedulian**:

1. **Muraja'ah terjadwal** — langkah pertama tiap sesi hafalan: uji ulang ayat
   yang sudah dihafal (`1..(startAyah hari ini - 1)`) sebelum menghafal ayat
   baru. Rentangnya **diturunkan dari rencana**, sudah dikembalikan di
   `GET /api/v1/hifz/plans/active` → `today.murajaahRange`
   (`backend-hafalan-spec.md` §5.3). Tidak butuh endpoint/tabel baru.
2. **Muraja'ah bebas** — user membuka surah pilihan di mushaf dengan teks
   tersembunyi (`/hifz/murajaah?page=N`). Membuka mushaf memakai endpoint Qur'an
   eksisting; yang baru: **catat hasil review** dan **status mastery**.
3. **Koreksi suara (ASR) — MVP** — user merekam lafalan, backend menilai
   **urutan kata + kata terlewat** (bukan tajwid per-huruf), mengembalikan status
   per kata, dan mobile mewarnai teks (benar = normal, salah = merah, terlewat =
   putus-putus). Ini menggantikan "reveal berdasar energi suara" yang sekarang
   dipakai `hifz_murajaah_view.dart`.

Konsep kunci yang perlu backend sediakan:

| Hal | Nilai |
| --- | --- |
| Mastery per surah | `hafal` (kuat) vs `murajaah` (perlu diulang) |
| Antrean due | surah hafalan yang `lastReviewedAt` sudah melewati ambang |
| Pencatatan review | `passed`/`failed` → menggerakkan mastery & `lastReviewedAt` |
| Koreksi suara | forced alignment per kata, urutan + terlewat saja |
| Auth | API Security Headers + Bearer Token |
| Sumber kebenaran | Server; klien tidak menyimpan mastery/hasil secara optimis |

Mobile saat ini memakai dummy (`hifzDemoMemorizedSurahs`, `hifzDemoWords`) dan
reveal berdasar energi. Dokumen ini menetapkan API agar mastery & hasil koreksi
berasal dari data nyata.

---

## 2. Model data

### 2.1 `hifz_reviews` — riwayat review

```sql
CREATE TABLE hifz_reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    surah_number INTEGER NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
    result TEXT NOT NULL CHECK (result IN ('passed','failed')),
    attempt_id UUID REFERENCES hifz_recitation_attempts(id) ON DELETE SET NULL,
    reviewed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_hifz_reviews_user_surah
    ON hifz_reviews (user_id, surah_number, reviewed_at DESC);
```

Satu baris = satu kali review satu surah. `attempt_id` (opsional) mengaitkan
review ke hasil koreksi suara (§2.3) supaya bisa dirunut. Sumber hafalan (surah
mana yang dihafal, berapa ayat) **tidak** di-duplikasi — dari
`hifz_plans`/`hifz_days` yang `completed` (`backend-hafalan-spec.md` §3).

### 2.2 `lastReviewedAt` & mastery (diturunkan, bukan kolom)

- `lastReviewedAt` satu surah = `reviewed_at` review `passed` **terakhir**, atau
  `completed_at` rencana hafalan bila belum pernah di-review.
- `mastery` diturunkan dari `lastReviewedAt`:

  | Kondisi | Mastery |
  | --- | --- |
  | `lastReviewedAt` dalam `masteryFreshnessDays` terakhir (default **30 hari**) | `hafal` |
  | selainnya | `murajaah` |

  `masteryFreshnessDays` = konfigurasi server (bukan hardcode tersebar).

### 2.3 `hifz_recitation_attempts` — hasil koreksi suara

```sql
CREATE TABLE hifz_recitation_attempts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    surah_number INTEGER NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
    verse_keys JSONB NOT NULL,          -- array string, mis. ["67:1","67:2"]
    audio_ref TEXT,                     -- file audio sementara (TTL pendek)
    overall_score NUMERIC(3,2) NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('passed','needs_repeat')),
    words_result JSONB NOT NULL,        -- bentuk §5.3.2
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_hifz_recitation_user
    ON hifz_recitation_attempts (user_id, created_at DESC);
```

> **Privasi:** `audio_ref` menunjuk file sementara yang **dihapus setelah dinilai**
> (atau TTL singkat untuk debug). `words_result` (skor) disimpan permanen; audio
> tidak.

---

## 3. Tangga review (spaced repetition) — sederhana

Untuk muraja'ah bebas, memakai **tangga interval tetap**, bukan SM-2 penuh
(terlalu berat untuk MVP). Tangga ini hanya memengaruhi **kapan surah muncul di
antrean due**, bukan memindahkan data hafalan:

```
review passed ke-1 → next review +1 hari
review passed ke-2 → next review +3 hari
review passed ke-3 → next review +7 hari
review passed ke-4 → next review +14 hari
review passed ke-5 → next review +30 hari
review passed ke-6 → surah dianggap `hafal` (keluar antrean sampai ambang mastery)
review failed     → turun satu anak tangga (tetap dihitung, tidak hilang)
```

Implementasi backend: simpan `review_stage` (0..6) per surah (tabel terpisah
`hifz_murajaah_state`, atau diturunkan dari `hifz_reviews`). `next_review_at`
dihitung server saat review dicatat; klien hanya membaca.

> **Alternatif paling malas (rekomendasi MVP):** tanpa `review_stage`, cukup
> `lastReviewedAt` + aturan mastery §2.2. Antrean due = surah `murajaah` yang
> `lastReviewedAt` melewati ambang. Tangga penuh diadopsi belakangan. Pilihan di §7.

---

## 4. Koreksi suara muraja'ah (ASR) — MVP

### 4.1 Prinsip: forced alignment, bukan STT generik

STT generik (Google/Whisper bawaan) buruk untuk Al-Qur'an (tajwid, makhraj,
harakat tidak dikenali sebagai "salah"). Yang dibutuhkan **forced alignment**:
teks target **sudah diketahui** (`words[]` dari `GET /api/v1/quran/*`), model
cukup menjajarkan audio ke teks itu dan menilai kemiripan per kata.

**Cakupan MVP (disepakati):**

| Hal | MVP | Bukan MVP (tunda) |
| --- | --- | --- |
| Urutan kata | ✅ deteksi salah urutan / substitusi | — |
| Kata terlewat | ✅ deteksi kata yang tidak terucap | — |
| Harakat dasar | ❌ | fase lanjut |
| Tajwid per-huruf (mad/ghunnah/qalqalah) | ❌ | fase lanjut |

### 4.2 Alur: rekam halaman → kirim → nilai → warnai

Mobile merekam **sekali** (satu halaman / rentang), lalu mengirim audio + daftar
`verseKeys` dalam **satu request**. Backend menjajarkan audio ke teks tiap ayat
(`words[]`) dan mengembalikan hasil **per ayat → per kata**. Unit penilaiannya
**per ayat**; jumlah round-trip tetap satu.

```
1. User buka mushaf muraja'ah, teks TERSEMBUNYI.
2. User tekan rekam → lafalkan → selesai.
3. Flutter unggah audio + verseKeys[] (ayat pada halaman/rentang) → §5.3.
4. Backend panggil ASR pihak ketiga (forced alignment) → skor per kata.
5. Flutter menyingkap teks + mewarnai:
   - benar    → tinta normal (ink)
   - salah    → merah + garis bawah
   - terlewat → muted + garis bawah putus-putus
```

### 4.3 Provider & latensi

- **Provider:** API pihak ketiga (Quran ASR / forced alignment) — opsi A di
  `hifz-memorization.md` §2.2. Backend mengirim audio + teks target (`words[]`),
  menerima skor per kata. Self-host Whisper = opsi skala lanjut (privacy/kuota).
- **Latensi:** respons **sinkron** (disepakati). Backend + mobile menampilkan
  loading yang jelas; bila nyatanya > ~8 detik, baru pindah ke async job + polling.
- **Privasi:** audio dihapus setelah dinilai (TTL singkat). Perlu consent sebelum
  rekam pertama (izin mikrofon OS + penjelasan "audio diproses untuk koreksi,
  tidak disimpan").

---

## 5. API Contract

### 5.1 `GET /api/v1/hifz/murajaah/due` — Antrean muraja'ah

Surah hafalan yang perlu di-review hari ini (untuk muraja'ah bebas dan widget
"Muraja'ah hari ini" di dashboard).

- **Auth:** API Security Headers + Bearer Token.

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "due": [
      {
        "surahNumber": 78,
        "name": "An-Naba",
        "memorizedVerses": 40,
        "mastery": "murajaah",
        "lastReviewedAt": "2026-10-30T04:00:00Z",
        "overdueDays": 22
      },
      {
        "surahNumber": 1,
        "name": "Al-Fatihah",
        "memorizedVerses": 7,
        "mastery": "murajaah",
        "lastReviewedAt": "2026-11-10T04:00:00Z",
        "overdueDays": 11
      }
    ],
    "scheduledToday": {
      "planId": "e0f1a2b3-1234-5678-90ab-cdef12345678",
      "surahNumber": 67,
      "murajaahRange": { "startAyah": 1, "endAyah": 5 }
    }
  }
}
```

- `due[]` = surah `murajaah` yang lewat ambang, urut `lastReviewedAt` naik
  (paling lama didahulukan). `overdueDays` = hari sejak `lastReviewedAt`.
- `scheduledToday` = muraja'ah terjadwal dari rencana aktif (sama dengan
  `today.murajaahRange` di `backend-hafalan-spec.md` §5.3). `null` bila tidak
  ada rencana aktif atau hari pertama.
- Bila keduanya kosong → mobile tampil keadaan kosong.

### 5.2 `POST /api/v1/hifz/murajaah/reviews` — Catat hasil review

Dipakai saat user selesai muraja'ah bebas dan menandai hasil. Menambah baris
`hifz_reviews` dan memperbarui `lastReviewedAt`/mastery.

- **Auth:** API Security Headers + Bearer Token.

**Request Body:**

```json
{
  "surahNumber": 78,
  "result": "passed",
  "attemptId": "a1b2c3d4-1234-5678-90ab-cdef12345678"
}
```

- `result`: `passed`/`failed`. Bila ada hasil koreksi suara, mobile mengisi
  `result = "passed"` otomatis saat ASR `status == "passed"`; selain itu user
  menekan manual. `attemptId` opsional untuk menautkan ke §5.3.

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "surahNumber": 78,
    "mastery": "hafal",
    "lastReviewedAt": "2026-11-21T06:00:00Z"
  }
}
```

> `result: "failed"` → `lastReviewedAt` **tidak** maju, mastery tetap/naik ke
> `murajaah`.

### 5.3 `POST /api/v1/hifz/recitation` — Koreksi suara (shared)

Endpoint **bersama** untuk muraja'ah (banyak ayat) dan uji tilawah hafalan
(satu ayat). Ini endpoint kanonik; `docs/hifz-memorization.md` §4.3 merujuk ke
sini.

- **Auth:** API Security Headers + Bearer Token.
- **Content-Type:** `multipart/form-data`.

**Form fields:**

| Field | Tipe | Wajib | Keterangan |
| --- | --- | --- | --- |
| `audio` | file | ya | opus/m4a/wav (hasil `record` mobile) |
| `verseKey` | string | salah satu | satu ayat, mis. `"67:1"` (uji tilawah) |
| `verseKeys` | JSON array string | salah satu | daftar ayat, mis. `["67:1","67:2"]` (muraja'ah) |

Wajib kirim **tepat satu** dari `verseKey` / `verseKeys`.

**Validasi hard boundary (server, bukan UI):**

- `verseKey`/`verseKeys` harus dalam rentang yang **sudah dihafal** user
  (dari `hifz_days` completed + rencana aktif) — muraja'ah hanya menguji hafalan
  yang memang sudah dimiliki.
- Untuk uji tilawah (hafalan baru): `verseKey` harus dalam rentang hari berjalan.

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "attemptId": "a1b2c3d4-1234-5678-90ab-cdef12345678",
    "overallScore": 0.82,
    "status": "needs_repeat",
    "verses": [
      {
        "verseKey": "67:1",
        "verseNumber": 1,
        "words": [
          { "position": 1, "text": "تَبَارَكَ", "status": "correct",   "score": 0.97 },
          { "position": 2, "text": "الَّذِي",  "status": "incorrect", "score": 0.41 },
          { "position": 3, "text": "بِيَدِهِ", "status": "skipped",   "score": 0.0  }
        ]
      }
    ]
  }
}
```

- `position` cocok dengan `words[].position` di `GET /api/v1/quran/*` (§2.3
  api-contract) → mobile tinggal mewarnai kata yang sudah dirender.
- `words[].status`: `correct` | `incorrect` | `skipped`. MVP hanya urutan +
  terlewat (tidak ada nilai tajwid per-huruf).
- `overallScore` (0..1) & `status` keseluruhan (`passed`/`needs_repeat`) dihitung
  server. Ambang default: `passed` bila `overallScore >= 0.70` (kalibrasi nyata,
  §7).
- `verses[]` selalu array; untuk `verseKey` tunggal tetap satu elemen — bentuk
  respons seragam untuk kedua pemanggil.

---

## 6. Error tambahan

| HTTP | Code | Kapan |
| --- | --- | --- |
| `422` | `MURAJAAH_INVALID_SURAH` | `surahNumber` di luar 1–114 / bukan surah yang sudah dihafal |
| `422` | `MURAJAAH_INVALID_RESULT` | `result` selain `passed`/`failed` |
| `409` | `MURAJAAH_VERSE_NOT_MEMORIZED` | `verseKey` di luar rentang yang sudah dihafal |
| `422` | `RECITATION_AUDIO_INVALID` | format/kualitas audio tidak bisa diproses |
| `422` | `RECITATION_VERSE_KEYS_REQUIRED` | tidak ada `verseKey` / `verseKeys` (atau keduanya) |
| `503` | `RECITATION_PROVIDER_UNAVAILABLE` | provider ASR tidak bisa dihubungi |
| `422` | `RECITATION_PRO_REQUIRED` | (bila di-gate Pro, §7) |

Kode error didaftarkan juga di `docs/api-contract.md` §10 saat kontrak final.

---

## 7. Keputusan yang butuh konfirmasi

**Sudah disepakati (mode MVP):**

- Granularitas penilaian: **per ayat**.
- Output: **status per kata** (`correct`/`incorrect`/`skipped`).
- Provider: **API pihak ketiga** (forced alignment).
- Respons: **sinkron**.
- Endpoint: **berbagi satu** (`POST /api/v1/hifz/recitation`).
- Kedalaman: **urutan kata + terlewat saja**.

**Masih terbuka:**

1. **Model mastery**: cukup `lastReviewedAt` + ambang (rekomendasi) vs tangga
   `review_stage` 0..6 penuh (§3)?
2. **`masteryFreshnessDays`**: default 30 hari, atau lain? Menentukan seberapa
   sering surah "jatuh" ke `murajaah`.
3. **Threshold `passed`**: `overallScore >= 0.70` (usulan), butuh kalibrasi
   nyata per provider.
4. **Gating Pro**: apakah koreksi suara fitur Pro (`RECITATION_PRO_REQUIRED`)?
5. **Tampilan hasil di mushaf**: mobile MVP menampilkan hasil per kata di panel
   terpisah (karena `MushafMadinahPage` belum render per kata), atau langsung
   overlay warna di mushaf? (keputusan mobile, bukan backend — tapi memengaruhi
   prioritas integrasi.)
6. **`result` auto vs manual** (§5.2): otomatis dari ASR saat `passed`, atau
   selalu konfirmasi user? Rekomendasi MVP: auto untuk `passed`, manual untuk
   `needs_repeat`.

---

## 8. Definition of Done (backend)

- [ ] Migrasi `hifz_reviews` + `hifz_recitation_attempts` (+ `hifz_murajaah_state` bila tangga §3 dipakai).
- [ ] Aturan mastery §2.2 + `lastReviewedAt` diturunkan dari `completed_at` rencana.
- [ ] `GET /murajaah/due` mengembalikan antrean due + `scheduledToday` (§5.1).
- [ ] `POST /murajaah/reviews` mencatat review + memperbarui mastery (§5.2).
- [ ] `POST /recitation` memvalidasi boundary hafalan + memanggil ASR + menyimpan attempt (§5.3).
- [ ] Audio dihapus setelah dinilai (TTL singkat), `words_result` permanen.
- [ ] Unit test: mastery fresh→`hafal`, overdue→`murajaah`, failed tidak maju, boundary `verseKey`.
- [ ] Kode error §6 terdaftar di `api-contract.md` §10.

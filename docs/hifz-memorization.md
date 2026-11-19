# Hifz (Mode Hafalan) & Koreksi Tilawah — Spesifikasi & Analisis

**Status:** Draft untuk review — belum diimplementasikan.
**Terakhir diperbarui:** 2026-11-18
**Rujukan:** `docs/prd-mvp.md` §6.4 & §12, `docs/design-system.md`, `docs/api-contract.md`, `docs/flutter-tech-stack.md`, `docs/audio.md`, `docs/quran-tajweed-reader.md`.

Dokumen ini memuat dua hal yang diminta user sekaligus:

1. **Mode hafalan** — alur produk yang memudahkan user menghafal Al-Qur'an (hifzh + muraja'ah).
2. **Koreksi tilawah suara** — aplikasi mendengarkan bacaan user, menilai benar/salah per kata, dan menampilkan hasilnya (kata benar = normal, salah = merah).

---

## 0. Ringkasan Eksekutif

| Aspek | Kesimpulan |
|---|---|
| Fitur hafalan | Layak, mengikuti pedagogi tahfizh baku. Bisa dibangun di atas infrastruktur Quran & audio yang **sudah ada** (murottal `just_audio`, data `words[]`, mushaf). |
| Koreksi suara | **Bagian tersulit & termahal.** Bukan STT generik — butuh ASR khusus Quran / *forced alignment* ke teks ayat yang sudah diketahui. |
| Urutan yang benar | **Hafalan dulu (tanpa AI suara), koreksi suara belakangan.** Keduanya dipisah jadi fase berbeda (lihat §8). |
| Ketergantungan baru | Mikrofon + recorder (`record`), permission handler. ASR **di server**, bukan di Flutter. |
| Warna merah | Token semantik **terpisah** (`RecitationFeedbackColors`), mengikuti preseden `TajweedColors` — bukan tambahan ke `QurafyColors`. |
| Monetisasi | Direkomendasikan sebagai fitur **Pro** untuk bagian koreksi suara (biaya ASR per menit). Perlu keputusan (§10). |

**Posisi vs roadmap:** `prd-mvp.md` §12 menaruh "Hifz/Memorization tracker + review flow" di **Phase 4**. Dokumen ini memajukan diskusinya menjadi spesifikasi, tidak mengubah urutan backlog tanpa keputusan user.

---

## 1. Analisis Alur Hafalan (Pedagogi)

Metode tahfizh yang umum dipakai (sekolah tahfizh, metode talaqqi) punya urutan tetap. Produk tinggal menerjemahkannya jadi layar & state. **Tidak perlu menemukan metode baru.**

### 1.1 Siklus menghafal satu potongan (segmen)

```
1. TALQIN (dengar)      → dengar qari, tirukan.  Target: telinga kenal bunyi benar.
2. BIN-NAZHAR (baca)    → baca sambil melihat teks, ulang-ulang sampai lancar.
3. HIFZH / TIKRAR       → tutup teks, lafalkan dari hafalan, buka untuk cek.
                           Ulangi sampai hafal tanpa melihat.
4. TASMI' (uji)         → lafalkan penuh tanpa teks. Nilai sendiri ATAU (fase 2)
                           dinilai otomatis via koreksi suara.
5. MURAJA'AH (review)   → ulangi hafalan lama dengan interval menjauh (spaced
                           repetition) supaya tidak lupa.
```

### 1.2 Prinsip produk (diterjemahkan dari PRD Khatam)

> **"Plan the memorization, not just display the Quran."** Sebagaimana Khatam punya "target & jadwal harian", Hifz punya **target hafalan + antrean harian (hafalan baru + muraja'ah)**.

Konsekuensi desain:

- **1 user = banyak `HifzGoal`** (berbeda dengan Khatam yang 1 active plan). User boleh hafal beberapa surah sekaligus.
- **Setiap hari = dua pekerjaan**: (a) hafalan baru (segmen baru), (b) review (segmen lama yang jatuh tempo).
- **Muraja'ah wajib**, bukan opsional — ini pembeda utama antara "hafal lalu lupa" vs "hafal kuat". Tanpa review, fitur hafalan tidak bernilai.

### 1.3 Skala penguasaan (mastery) — netral, bukan merah

Tidak seperti Khatam yang statusnya cuma `completed`/`missed`, hafalan butuh skala progres. Mengikuti prinsip desain §3 (`missed` tidak pakai merah), skala ini **netral**:

| Level | Arti | Kapan |
|---|---|---|
| `new` | Segmen baru, belum selesai dihafal | Saat segmen dibuat / hari ini |
| `learning` | Sedang dihafal, masih sering salah | Setelah sesi hafalan pertama |
| `reviewing` | Sudah hafal, masuk antrean muraja'ah | Setelah `learning` |
| `mastered` | Hafal kuat, interval review sudah panjang | Setelah lolos semua anak tangga review |

> Transisi antar level dihitung **backend** (source of truth, konsisten Rule 10 PRD Khatam), bukan disimpan optimis di Flutter.

### 1.4 Jadwal muraja'ah (spaced repetition) — sederhana

Pakai **tangga interval tetap**, bukan SM-2 penuh (terlalu berat untuk MVP dan tidak diminta):

```
review sukses ke-1 → ulangi +1 hari
review sukses ke-2 → ulangi +3 hari
review sukses ke-3 → ulangi +7 hari
review sukses ke-4 → ulangi +14 hari
review sukses ke-5 → ulangi +30 hari
review sukses ke-6 → mastered
review gagal       → turun satu anak tangga (tetap dihitung, tidak hilang)
```

`next_review_at` dihitung backend saat review dicatat. Tangga ini konfigurasi (bukan hardcode tersebar di kode).

---

## 2. Analisis Koreksi Suara (Realita Teknis)

### 2.1 Mengapa ini sulit — dan kenapa STT generik gagal

Koreksi tilawah bukan sekadar *speech-to-text*:

- STT generik (Google/Whisper bawaan) dilatih untuk percakapan, **sangat buruk** untuk bahasa Arab Al-Qur'an: tajwid, makhraj, harakat, mad, ghunnah — tidak dikenali sebagai "kata yang salah" tapi sebagai "kata lain".
- Yang dibutuhkan bukan transkripsi terbuka, melainkan **forced alignment**: teks target **sudah diketahui** (ayat yang sedang dihafal), jadi model cukup menjajarkan audio ke teks itu dan menilai kemiripan per kata/huruf. Ini jauh lebih mudah & akurat daripada transkripsi bebas.
- Menilai *tajwid* (panjang mad, dengung, qalqalah) jauh lebih sulit daripada menilai *urutan kata*. Untuk fase awal, cukup nilai **urutan & kejelasan kata**; penilaian tajwid per-huruf adalah fase lanjut.

### 2.2 Opsi penyedia ASR Quran

| Opsi | Cara | Biaya | Akurasi | Rekomendasi |
|---|---|---|---|---|
| **A. API pihak ketiga** (mis. layanan Quran ASR / alignment) | Backend panggil API eksternal, kirim audio + teks target, terima skor per kata | Per menit / langganan | Tinggi, terkelola | ✅ **Start di sini** |
| **B. Self-host model** (Whisper fine-tune Quran, atau model alignment open-source) | Backend/worker Go-Python dengan GPU | Infra GPU + upkeep | Tinggi, tapi perlu tim ML | Untuk skala besar / privasi ketat |
| **C. Build sendiri** | — | Sangat tinggi | — | ❌ Tidak direkomendasikan |

> **Keputusan ini membutuhkan konfirmasi user** (§10) — pilihan provider menentukan integrasi backend, biaya per user, dan kebijakan privasi audio. Dokumen ini mengasumsikan **Opsi A** (paling cepat tervalidasi) sebagai baseline.

### 2.3 Alur koreksi (disarankan: rekam → kirim → nilai → tampil)

**Jangan** mulai dengan streaming real-time (koreksi per kata sambil bicara) — kompleksitasnya jauh lebih tinggi (WebSocket, buffer, endpointing otomatis). Mulai dari **rekam-per-segmen**:

```
1. User buka sesi hafalan, teks ayat TERSEMBUNYI.
2. User menekan "Rekam" → lafalkan ayat dari hafalan → "Selesai".
3. Flutter unggah audio + ayat target ke backend (multipart).
4. Backend panggil ASR → dapat skor per kata → kembalikan hasil.
5. Flutter TAMPILKAN teks ayat kembali:
   - kata benar    → tinta normal (ink)
   - kata salah    → merah (+ penanda non-warna, §6.3)
   - kata terlewat  → ditandai "terlewat"
```

### 2.4 Latensi & antarmuka

- Panggilan ASR bisa memakan 1–5 detik untuk satu ayat. Pakai **state loading** yang jelas (bukan freeze).
- Untuk ayat panjang / potongan besar, kirim **satu ayat per permintaan** (granularitas per ayat = paling sederhana dan presisi).
- Respons **sinkron** untuk MVP. Bila latensi ternyata > ~8 detik, baru pindah ke pola async job + polling.

### 2.5 Privasi & retensi audio

- Audio user adalah data sensitif. **Jangan simpan permanen.** Setelah dinilai, hapus (atau TTL singkat untuk debug).
- Perlu **consent** sebelum rekam pertama (izin mikrofon OS + penjelasan singkat "audio diproses untuk koreksi, tidak disimpan").

---

## 3. Domain Model

Mengikuti model relasi PRD §6 (JSONB untuk range, status enum). Tabel hafalan adalah domain baru, terpisah dari Khatam — **tidak** di-merge ke folder/tabel Khatam (AGENTS.md §8).

### 3.1 Entity Relationship

```
User (1) ──── (0..N) HifzGoal
                      │
                      └── (1..N) HifzSegment          # satu potongan hafalan
                                     │
                                     ├── (0..N) HifzRecitationAttempt   # hasil koreksi suara
                                     └── (0..N) HifzReview              # riwayat muraja'ah
```

### 3.2 Entitas

**`hifz_goals`**
| Field | Type | Notes |
|---|---|---|
| id | UUID | PK |
| user_id | TEXT | FK → users.id |
| name | TEXT | label, mis. "Surah Al-Mulk" |
| start_position | JSONB | `ReadingPosition` (lihat §3.1 api-contract) |
| end_position | JSONB | `ReadingPosition` |
| target_date | DATE | nullable; tanpa target = hafal bebas tempo |
| status | ENUM('active','completed','cancelled') | |
| created_at / updated_at | TIMESTAMPTZ | |

**`hifz_segments`**
| Field | Type | Notes |
|---|---|---|
| id | UUID | PK |
| goal_id | UUID | FK → hifz_goals.id |
| order_index | INTEGER | urutan hafalan |
| start_position | JSONB | `ReadingPosition` |
| end_position | JSONB | `ReadingPosition` |
| status | ENUM('new','learning','reviewing','mastered') | lihat §1.3 |
| repetition_count | INTEGER | jumlah tikrar tercatat |
| review_stage | INTEGER | anak tangga muraja'ah (0..6), §1.4 |
| last_reviewed_at | TIMESTAMPTZ | nullable |
| next_review_at | TIMESTAMPTZ | nullable; null saat `new`/`learning` |
| created_at / updated_at | TIMESTAMPTZ | |

> **Granularitas segmen:** satu segmen = satu ayat, atau rentang pendek (mis. 1 halaman). Satu ayat direkomendasikan untuk MVP karena paling selaras dengan koreksi suara per-ayat (§2.3) dan data `words[]`.

**`hifz_reviews`** (riwayat muraja'ah)
| Field | Type | Notes |
|---|---|---|
| id | UUID | PK |
| segment_id | UUID | FK → hifz_segments.id |
| result | ENUM('passed','failed') | |
| reviewed_at | TIMESTAMPTZ | |

**`hifz_recitation_attempts`** (hasil koreksi suara)
| Field | Type | Notes |
|---|---|---|
| id | UUID | PK |
| segment_id | UUID | FK → hifz_segments.id |
| audio_ref | TEXT | referensi file audio sementara (TTL pendek / dihapus setelah dinilai) |
| overall_score | NUMERIC(3,2) | 0.00–1.00 |
| status | ENUM('passed','needs_repeat') | |
| words_result | JSONB | skor per kata (bentuk §4.4) |
| created_at | TIMESTAMPTZ | |

---

## 4. API Contract (penambahan)

Semua endpoint: **Auth:** API Security Headers + Bearer Token. Naming `camelCase`, envelope `{code, message, data}` (mengikuti `api-contract.md` §0).

### 4.1 Goal

```http
POST   /api/v1/hifz/goals               # buat target hafalan
GET    /api/v1/hifz/goals               # daftar goal user
GET    /api/v1/hifz/goals/:id           # detail goal + daftar segmen
PATCH  /api/v1/hifz/goals/:id           # ubah target_date / range
POST   /api/v1/hifz/goals/:id/cancel
```

**`POST /api/v1/hifz/goals`** — request:

```json
{
  "name": "Surah Al-Mulk",
  "startPosition": { "surah": 67, "verse": 1 },
  "endPosition":   { "surah": 67, "verse": 30 },
  "targetDate": "2026-12-31"
}
```

### 4.2 Segmen & antrean harian

```http
GET /api/v1/hifz/today                                  # hafalan baru + muraja'ah hari ini
POST /api/v1/hifz/segments/:id/progress                 # catat tikrar / naik level
POST /api/v1/hifz/segments/:id/review                   # catat hasil muraja'ah (passed/failed)
GET /api/v1/hifz/reviews/due                            # antrean review jatuh tempo
```

**`POST /api/v1/hifz/segments/:id/review`** — request:

```json
{ "result": "passed" }
```

Response `data` berisi `reviewStage` baru + `nextReviewAt` (dihitung backend).

### 4.3 Koreksi suara

```http
POST /api/v1/hifz/segments/:id/recitation
```

- **Content-Type:** `multipart/form-data`
- **Field:** `audio` (file, opus/m4a/wav), `verseKey` (ayat yang dihafal, mis. `"67:1"`).
- Backend memvalidasi `verseKey` masih dalam rentang segmen (hard boundary, konsisten spirit PRD §5.4).
- Backend meneruskan ke ASR (eksternal/self-host), lalu mengembalikan skor per kata.

### 4.4 Bentuk hasil koreksi (response `200 OK`)

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "attemptId": "a1b2c3d4-...",
    "overallScore": 0.82,
    "status": "needs_repeat",
    "words": [
      { "position": 1, "text": "تَبَٰرَكَ",   "status": "correct",   "score": 0.97 },
      { "position": 2, "text": "ٱلَّذِي",    "status": "incorrect", "score": 0.41 },
      { "position": 3, "text": "بِيَدِهِ",   "status": "skipped",   "score": 0.0  }
    ]
  }
}
```

- `position` cocok dengan `words[].position` di `api-contract.md` §2.3 → mobile tinggal mewarnai kata yang sudah dirender.
- `status`: `correct` | `incorrect` | `skipped`.
- `overallScore` & `status` keseluruhan dihitung backend (ambang batas = keputusan §10).

### 4.5 Error tambahan

| HTTP | Code | Kapan |
|---|---|---|
| 404 | `HIFZ_GOAL_NOT_FOUND` | goal bukan milik user / tidak ada |
| 409 | `HIFZ_SEGMENT_OUT_OF_RANGE` | `verseKey` di luar rentang segmen |
| 422 | `RECITATION_AUDIO_INVALID` | format/kualitas audio tidak bisa diproses |
| 422 | `RECITATION_PRO_REQUIRED` | koreksi suara = Pro (bila di-gate, §10) |

---

## 5. Alur & Layar (1 screen = 1 file)

Route terdaftar di `core/router/app_router.dart` (go_router), konsisten AGENTS.md §2.2.

| Layar | File (`features/hifz/presentation/pages/`) | Route | Isi |
|---|---|---|---|
| Dashboard hafalan | `hifz_home_page.dart` | `/hifz` | Daftar goal aktif, kartu "hafalan baru hari ini" + "muraja'ah hari ini", CTA masuk sesi |
| Buat/ubah target | `hifz_goal_page.dart` | `/hifz/goal` | Pilih surah/rentang, tanggal target opsional, ringkasan |
| Sesi hafalan | `hifz_session_page.dart` | `/hifz/session/:segmentId` | Siklus talqin → bin-nazhar → tikrar (lihat §5.1) |
| Uji tilawah (suara) | `hifz_recite_page.dart` | `/hifz/recite/:segmentId` | Rekam → kirim → tampil hasil koreksi (merah) |
| Antrean muraja'ah | `hifz_review_page.dart` | `/hifz/review` | Daftar review jatuh tempo, tandai passed/failed |

### 5.1 Sesi hafalan — satu layar, tiga mode (tab/stepper)

`HifzSessionPage` menyatukan tiga mode dalam satu alur, bukan tiga layar terpisah:

```
[ Dengar ] → [ Baca ] → [ Uji ]
   talqin     bin-nazhar   tasmi'/koreksi
```

- **Dengar (talqin):** putar murottal ayat (pakai `just_audio` + `audio.segments` yang sudah ada). Tombol "Ulangi" & "Putar ayat berikutnya".
- **Baca (bin-nazhar):** teks tampil, user membaca berulang. Tombol "Tambah tikrar" menambah `repetition_count`.
- **Uji (tasmi'):** dua pilihan —
  - **Manual:** teks tersembunyi, user lafalkan, tekan "Tampilkan" untuk cek sendiri, lalu tandai "Lancar / Perlu diulang".
  - **Suara (fase 2):** navigasi ke `HifzRecitePage` untuk koreksi otomatis.

> Manual dulu (fase 1) tanpa AI; suara menyusul di fase 2. Keduanya berbagi state segmen yang sama.

---

## 6. Design System

### 6.1 Warna koreksi — token terpisah, bukan `QurafyColors`

`design-system.md` §3 melarang merah di palet dasar. Preseden `quran-tajweed-reader.md` §4 sudah membuka jalan: warna semantik khusus domain ditaruh di **`ThemeExtension` terpisah**, bukan di `QurafyColors`. Koreksi tilawah mengikuti pola itu:

| Token | Light | Dark | Dipakai untuk |
|---|---|---|---|
| `correct` | — (tinta `ink`) | — (tinta `ink`) | Kata yang benar dibiarkan normal, sesuai permintaan user |
| `incorrect` | `#D92D20` | `#F97066` | Kata salah (merah) |
| `skipped` | `muted` + underline putus-putus | `muted` + underline putus-putus | Kata terlewat |

`RecitationFeedbackColors` (`ThemeExtension`) berisi `incorrect`; `correct` **tidak butuh warna** karena "benar = normal".

> **Kenapa bukan merah di `QurafyColors`:** merah di sini adalah warna *huruf yang dikoreksi*, bukan status UI (error/danger). Ini sejajar dengan argumen tajwid doc §4: "qalqalah bukan status error, ia warna huruf".

### 6.2 Komponen

- **`QfRecitationWord`** — satu kata ayat yang bisa diwarnai `correct`/`incorrect`/`skipped`. Dibangun di atas rendering per-kata yang sudah ada (`QfFlowingWord` / `words[]`).
- **`HifzGoalCard`** — kartu target hafalan (flat, border tipis, konsisten §7.2 design-system). Bukan gradient gelap (itu khusus Khatam).
- **`ReviewDueCard`** — kartu antrean muraja'ah.

### 6.3 Aksesibilitas (wajib, design-system §13)

Merah **tidak boleh satu-satunya pembawa makna** (colorblind-safe):

- Kata salah: merah **+ garis bawah bergelombang**.
- Kata terlewat: `muted` **+ garis bawah putus-putus** + label "terlewat".
- Ada label teks ringkas hasil keseluruhan ("1 kata salah, 1 terlewat") di bawah ayat.

### 6.4 Ikon & copy

- Ikon line/outline (Lucide) konsisten §10 design-system.
- Label sentence-case, bukan uppercase-tracking (§3 AGENTS.md): "Hafalan baru hari ini", "Muraja'ah hari ini", "Uji hafalan".
- Tidak ada copy menyalahkan saat salah ("Belum tepat, coba lagi" — bukan "Salah!").

---

## 7. Arsitektur Flutter

### 7.1 Struktur folder

```
lib/features/hifz/
├── presentation/
│   ├── pages/          # 5 layar §5, satu file per layar
│   ├── widgets/        # HifzGoalCard, ReviewDueCard, dll (khusus fitur hifz)
│   └── bloc/           # HifzHomeBloc, HifzGoalBloc, HifzSessionBloc, HifzReciteBloc
├── domain/
│   ├── entities/       # HifzGoal, HifzSegment, RecitationResult, RecitationWord
│   ├── repositories/   # HifzRepository (abstract)
│   └── usecases/       # GetHifzToday, CreateHifzGoal, RecordReview, ScoreRecitation, dll
└── data/
    ├── models/         # ...Model + requests/ (DTO)
    ├── datasources/    # HifzRemoteDataSource
    └── repositories/   # HifzRepositoryImpl
```

`RecitationFeedbackColors` di `lib/core/design_system/`; `QfRecitationWord` di `lib/core/widgets/reader/` (dipakai oleh reader & mode hafalan — layak jadi core primitive, sama seperti `QfFlowingWord`).

### 7.2 Ketergantungan baru (perlu konfirmasi — AGENTS.md §8)

| Kebutuhan | Paket | Catatan |
|---|---|---|
| Rekam audio | `record` (rekomendasi) | Belum ada di tech-stack |
| Izin mikrofon | `permission_handler` | Untuk iOS/Android |
| ASR | **tidak ada di Flutter** | Diproses server (Go), bukan on-device |

> `just_audio` (playback) sudah ada; yang baru adalah **recording**, bukan playback.

### 7.3 Aturan lapisan (wajib)

- `domain/` murni Dart, tidak import Flutter/Dio (AGENTS.md §2.4).
- UI hanya dispatch event ke BLoC + konsumsi state (tidak ada `getIt<UseCase>()(...)` di widget).
- `HifzRemoteDataSource` = pure HTTP I/O; streaming/rekaman dikelola di BLoC/repository.
- Mutasi (`POST`) pakai request DTO di `data/models/requests/`, bukan map inline.
- Backend = source of truth untuk `reviewStage`, `nextReviewAt`, `status` segmen — Flutter tidak menyimpan hasil review secara optimis.

---

## 8. Roadmap Bertahap

**Fase A — Hifz core (tanpa AI suara).** Nilai tinggi, risiko rendah, tanpa ketergantungan ASR.

- [ ] Domain + migration: `hifz_goals`, `hifz_segments`, `hifz_reviews`.
- [ ] API §4.1–§4.2.
- [ ] Layar: dashboard, buat target, sesi (talqin via murottal + bin-nazhar + tikrar), review.
- [ ] Tangga muraja'ah (§1.4) + unit test domain.
- [ ] **Tasmi' manual** (self-check) sebagai pengganti koreksi suara untuk sementara.

**Fase B — Koreksi suara (rekam → kirim → nilai → tampil).**

- [ ] Integrasi ASR (provider dipilih di §10) di backend + `hifz_recitation_attempts`.
- [ ] API §4.3–§4.5.
- [ ] Rekam (izin mikrofon + `record`).
- [ ] `HifzRecitePage` + `QfRecitationWord` + `RecitationFeedbackColors`.
- [ ] Unit test parsing `words_result` + threshold.

**Fase C — opsional (belum diminta, tunda).**

- [ ] Streaming koreksi real-time.
- [ ] Penilaian tajwid per-huruf (mad/ghunnah/qalqalah) — bukan hanya urutan kata.
- [ ] Offline / cache segmen.

---

## 9. Risiko

| Risiko | Tingkat | Mitigasi |
|---|---|---|
| ASR Quran akurasi rendah / mahal | **Tinggi** | Fase A dulu (validasi alur tanpa AI); pilih provider & threshold lewat pilot kecil |
| Latensi ASR mengganggu UX | Sedang | Sinkron + loading state; pindah async job jika > 8 detik |
| Privasi audio user | Sedang | Consent + hapus audio setelah dinilai (TTL singkat) |
| Warna merah melanggar palet dasar | Rendah | Token `ThemeExtension` terpisah + penanda non-warna (§6.3) |
| Kompleksitas dianggap "sekadar STT" | Sedang | Dokumentasi ini + spike kecil sebelum komit |
| Review diabaikan user → hafalan cepat lupa | Sedang | Muraja'ah jadi pekerjaan harian wajib di dashboard, bukan fitur sampingan |

---

## 10. Keputusan yang Butuh Konfirmasi

1. **Penyedia ASR** (§2.2): API pihak ketiga (opsi A) vs self-host (opsi B)? Menentukan biaya, integrasi, dan privasi.
2. **Monetisasi**: koreksi suara sebagai fitur **Pro** (direkomendasikan, karena biaya per menit) atau gratis? Mempengaruhi gating & error `RECITATION_PRO_REQUIRED`.
3. **Threshold benar/salah**: berapa skor minimal dianggap "benar"? (default usulan: `correct ≥ 0.70`, `skipped` jika tidak terdeteksi sama sekali). Perlu kalibrasi nyata.
4. **Granularitas segmen**: satu ayat vs satu halaman per segmen (rekomendasi: satu ayat).
5. **Urutan backlog**: apakah Hifz benar-benar diprioritaskan sekarang, atau tetap di Phase 4 sambil menuntaskan Phase 8 (Subscription)?

---

## 11. Definition of Done

- [ ] Domain model §3 + migration, terpisah dari domain Khatam.
- [ ] Unit test logika hafalan: tangga muraja'ah, batas segmen, transisi level (§1.3–§1.4).
- [ ] API §4 kontrak final + validasi backend (bukan trust dari Flutter).
- [ ] 5 layar terdaftar di `app_router.dart` (go_router), 1 file per layar.
- [ ] BLoC lengkap: loading/error/success, tanpa panggilan UseCase langsung di widget.
- [ ] Koreksi suara: rekam → unggah → hasil per kata → merah untuk salah + penanda non-warna.
- [ ] `flutter analyze` bersih, `dart format lib test` bersih.
- [ ] Izin mikrofon & consent audio didokumentasikan.

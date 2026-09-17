# Product Requirement Document (PRD) — Bookmarks & Favorites Feature (Backend & API)

**Dokumen:** Spesifikasi Teknis & API Contract Backend untuk Fitur Ayat Favorit (Love) & Bookmark (Catatan Tadabbur).  
**Target Platform Backend:** Go (Golang) · PostgreSQL · Redis Cache · REST API.

---

## 1. Latar Belakang & Domain Model

Fitur Simpanan Ayat di Qurafy terbagi menjadi 2 use-case utama:

1. **Favorit (Love / Quick Bookmark)**:
   - Pengguna menandai ayat yang disukai dengan 1 klik (toggle on/off).
   - Tanpa input teks catatan.
   - Bersifat penanda ayat inspiratif / sering dibaca ulang.

2. **Bookmark & Catatan Tadabbur**:
   - Pengguna menyimpan ayat tertentu disertai **catatan refleksi / tadabbur pribadi**.
   - Mendukung operasi create, edit teks catatan, dan delete.

---

## 2. Database Schema (PostgreSQL Migration)

```sql
-- Enum tipe simpanan ayat
CREATE TYPE saved_verse_type AS ENUM ('favorite', 'bookmark');

-- Tabel simpanan ayat & catatan tadabbur
CREATE TABLE user_saved_verses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    surah_number INT NOT NULL CHECK (surah_number BETWEEN 1 AND 114),
    verse_number INT NOT NULL CHECK (verse_number >= 1),
    verse_key VARCHAR(16) NOT NULL, -- Contoh: "2:286"
    page_number INT NOT NULL CHECK (page_number BETWEEN 1 AND 604),
    juz_number INT NOT NULL CHECK (juz_number BETWEEN 1 AND 30),
    surah_name VARCHAR(100) NOT NULL,
    type saved_verse_type NOT NULL DEFAULT 'favorite',
    note TEXT NULL, -- Wajib untuk type 'bookmark', NULL untuk type 'favorite'
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- 1 user hanya boleh memiliki 1 record per (surah, verse, type)
    CONSTRAINT uq_user_verse_type UNIQUE (user_id, surah_number, verse_number, type)
);

-- Indeks performa query
CREATE INDEX idx_user_saved_verses_user_type ON user_saved_verses(user_id, type);
CREATE INDEX idx_user_saved_verses_lookup ON user_saved_verses(user_id, surah_number, verse_number);
```

---

## 3. REST API Contract

Base URL: `/api/v1/saved-verses`  
Semua endpoint mewajibkan header `Authorization: Bearer <accessToken>`.

### A. List Simpanan Ayat (Favorit / Bookmark)

- **HTTP Method:** `GET /api/v1/saved-verses`
- **Query Params:**
  - `type`: `favorite` | `bookmark` (Opsional, jika kosong mengembalikan semua).
  - `page`: `1` (Default)
  - `per_page`: `20` (Default, max `100`)

- **Response `200 OK`:**
```json
{
  "data": [
    {
      "id": "a3b8c9d0-1111-2222-3333-444455556666",
      "surahNumber": 2,
      "surahName": "Al-Baqarah",
      "verseNumber": 286,
      "verseKey": "2:286",
      "pageNumber": 49,
      "juzNumber": 3,
      "type": "bookmark",
      "note": "Pengingat utama saat merasa lelah menghadapi tantangan pekerjaan.",
      "createdAt": "2026-09-17T08:30:00Z",
      "updatedAt": "2026-09-17T08:30:00Z"
    }
  ],
  "meta": {
    "page": 1,
    "perPage": 20,
    "totalCount": 1,
    "totalPages": 1
  }
}
```

---

### B. Toggle Favorit Ayat (Quick Love)

- **HTTP Method:** `POST /api/v1/saved-verses/favorite`
- **Request Body:**
```json
{
  "surahNumber": 13,
  "verseNumber": 28,
  "verseKey": "13:28",
  "pageNumber": 252,
  "juzNumber": 13,
  "surahName": "Ar-Ra'd"
}
```
- **Response `200 OK` (Berhasil Ditambahkan / Dihapus - Idempotent):**
```json
{
  "data": {
    "id": "b4c9d0e1-2222-3333-4444-555566667777",
    "isFavorite": true,
    "surahNumber": 13,
    "verseNumber": 28
  },
  "message": "Ayat berhasil ditambahkan ke favorit"
}
```
*Catatan: Jika ayat sudah ada di favorit sebelumnya, sistem akan otomatis melakukan soft/hard delete dan mengembalikan `"isFavorite": false`.*

---

### C. Buat Bookmark & Catatan Tadabbur

- **HTTP Method:** `POST /api/v1/saved-verses/bookmark`
- **Request Body:**
```json
{
  "surahNumber": 2,
  "verseNumber": 286,
  "verseKey": "2:286",
  "pageNumber": 49,
  "juzNumber": 3,
  "surahName": "Al-Baqarah",
  "note": "Pengingat utama saat merasa lelah menghadapi tantangan pekerjaan."
}
```
- **Response `201 Created`:**
```json
{
  "data": {
    "id": "a3b8c9d0-1111-2222-3333-444455556666",
    "surahNumber": 2,
    "verseNumber": 286,
    "type": "bookmark",
    "note": "Pengingat utama saat merasa lelah menghadapi tantangan pekerjaan.",
    "createdAt": "2026-09-17T08:30:00Z"
  }
}
```

---

### D. Update Catatan Tadabbur

- **HTTP Method:** `PATCH /api/v1/saved-verses/bookmark/:id`
- **Request Body:**
```json
{
  "note": "Teks catatan tadabbur yang telah diperbarui."
}
```
- **Response `200 OK`:**
```json
{
  "data": {
    "id": "a3b8c9d0-1111-2222-3333-444455556666",
    "note": "Teks catatan tadabbur yang telah diperbarui.",
    "updatedAt": "2026-09-17T09:15:00Z"
  },
  "message": "Catatan tadabbur berhasil diperbarui"
}
```

---

### E. Hapus Simpanan Ayat (Bookmark / Favorit)

- **HTTP Method:** `DELETE /api/v1/saved-verses/:id`
- **Response `200 OK`:**
```json
{
  "message": "Simpanan ayat berhasil dihapus"
}
```

---

### F. Batch Verse Status Check (Untuk Reader Page)

Digunakan oleh aplikasi mobile saat memuat daftar ayat pada surah agar ikon Love/Bookmark langsung menyala sesuai state tersimpan user.

- **HTTP Method:** `GET /api/v1/saved-verses/status?surah=2`
- **Response `200 OK`:**
```json
{
  "data": {
    "favorites": [28, 255, 286],
    "bookmarked": [286]
  }
}
```

---

## 4. Business Rules & Validations

1. **Data Ownership**: User hanya dapat membaca, mengubah, dan menghapus ayat tersimpan miliknya sendiri (`user_id = auth.user_id`).
2. **Duplikasi**:
   - Menambahkan favorit yang sama akan memicu toggle off (hapus).
   - Menambahkan bookmark pada ayat yang sudah memiliki bookmark akan memperbarui (`UPSERT`) catatan tadabbur ayat tersebut.
3. **Validasi Batas Al-Qur'an**:
   - `surahNumber`: 1 – 114.
   - `pageNumber`: 1 – 604.
   - `juzNumber`: 1 – 30.
   - `note`: Maksimal 2.000 karakter.
4. **Caching & Invalidation**:
   - Cache status user tersimpan di Redis key `user:{userId}:verses_status:{surahNumber}` TTL 1 jam.
   - Setiap mutasi (`POST`/`PATCH`/`DELETE`) wajib menghapus cache Redis terkait.

---

## 5. Error Code Matrix

| HTTP Status | Error Code | Keterangan |
|---|---|---|
| `400` | `INVALID_PAYLOAD` | Payload JSON tidak valid atau melebihi 2.000 karakter. |
| `401` | `UNAUTHORIZED` | Token JWT kedaluwarsa atau tidak disertakan. |
| `404` | `SAVED_VERSE_NOT_FOUND` | ID simpanan ayat tidak ditemukan atau bukan milik user. |
| `422` | `OUT_OF_BOUNDS_VERSE` | Nomor surah, ayat, juz, atau halaman di luar batas mushaf. |
| `500` | `INTERNAL_SERVER_ERROR` | Kesalahan internal basis data. |

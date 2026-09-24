# Mobile Implementation Guide: Schedule Reflections (Sesi Curhat E2E Encrypted)

Dokumen ini adalah instruksi dan panduan requirement bagi tim mobile untuk mengintegrasikan fitur **Sesi Curhat (Schedule Reflection)** pasca-tilawah dengan **End-to-End (E2E) Encryption**.

---

## 1. Konsep & Alur Kerja E2E Encryption

```
[User Selesai Membaca]
          │
          ▼
[Input Mood & Tulis Curhat]
  - Pilih Feeling Emoji & Label
  - Tulis Refleksi Personal (Opsional)
          │
          ▼
[Client-Side E2E Encryption]
  - Enkripsi teks curhat langsung di device sebelum request dikirim
  - Encryption key user disimpan di Secure Storage lokal (KeyStore / Keychain)
  - Key TIDAK PERNAH dikirimkan ke server
          │
          ▼
[Kirim Payload ke Backend]
  - Panggil POST /schedules/:id/complete dengan membawa objek `reflection`
          │
          ▼
[Backend Blind Storage]
  - Backend hanya menyimpan ciphertext + metadata mood tanpa bisa mendekripsi
          │
          ▼
[Render & Dekripsi di Mobile]
  - Endpoint GET overview, schedules, active plan mengembalikan objek `reflection`
  - Mobile mendekripsi ciphertext secara lokal sebelum teks ditampilkan
```

---

## 2. Requirement Mobile

### 2.1 Keamanan & Enkripsi

- **Standar Enkripsi:** Gunakan cipher authenticated seperti `AES-256-GCM`.
- **Manajemen Kunci:** Private key user disimpan di hardware-backed secure storage lokal (`Keychain` iOS / `EncryptedSharedPreferences` / `KeyStore` Android).
- **Proses Kirim:** Ciphertext dikirim dalam string Base64 (`encryptedContent`) bersama nonce/IV (`encryptionIv`).
- **Proses Tampil:** Dekripsi dilakukan secara lokal di perangkat saat user membuka detail curhat.

### 2.2 Behavior Fitur

- Form curhat bersifat **opsional**. Jika user memilih lewati/tidak mengisi, field `reflection` boleh diabaikan atau dikirim `null`.
- Jika `reflection` ada pada jadwal:
  - Tampilkan icon / chip mood (`feelingEmoji` & `feelingLabel`) pada card jadwal di daftar schedules / overview.
  - Tampilkan teks hasil dekripsi saat modal/dialog riwayat tilawah dibuka.

---

## 3. Kontrak API

### 3.1 Submit Penyelesaian Tilawah & Curhat

- **Endpoint:** `POST /api/v1/tracker/khatam/schedules/:id/complete`
- **Headers:**
  - `Authorization: Bearer <token>`
  - `Content-Type: application/json`

**Request Body:**

```json
{
  "endPosition": {
    "page": 21,
    "surah": 2,
    "verse": 141
  },
  "endedAt": "2026-09-24T12:30:00Z",
  "durationSeconds": 1200,
  "requestId": "req-complete-123",
  "reflection": {
    "feelingEmoji": "🤲",
    "feelingLabel": "Tenang & Bersyukur",
    "encryptedContent": "U2FsdGVkX1+vupppZksvRf5pq5g5XjFRIipRkw++0019uqYsXIPL...",
    "encryptionIv": "dGVzdC1pdi12YWx1ZQ=="
  }
}
```

_Catatan: Objek `reflection` bersifat opsional._

**Response `200 OK`:**

```json
{
  "code": "200",
  "message": "Success complete reading schedule",
  "data": {
    "scheduleId": "s1234567-1234-5678-90ab-cdef12345678",
    "status": "completed",
    "isPlanCompleted": false,
    "progress": {
      "dayNumber": 1,
      "totalDays": 30,
      "percentCompleted": 3,
      "daysRemaining": 29,
      "streak": 1,
      "exactDaysDone": 1,
      "hasMissedSchedule": false,
      "missedDaysCount": 0
    },
    "reflection": {
      "id": "ref-1234567-1234-5678-90ab-cdef12345678",
      "scheduleId": "s1234567-1234-5678-90ab-cdef12345678",
      "feelingEmoji": "🤲",
      "feelingLabel": "Tenang & Bersyukur",
      "encryptedContent": "U2FsdGVkX1+vupppZksvRf5pq5g5XjFRIipRkw++0019uqYsXIPL...",
      "encryptionIv": "dGVzdC1pdi12YWx1ZQ==",
      "createdAt": "2026-09-24T12:30:00Z"
    }
  }
}
```

---

### 3.2 Mengambil Riwayat Jadwal & Curhat

Objek `reflection` otomatis disertakan (bernilai `null` jika belum ada curhat) pada:

1. **`GET /api/v1/tracker/khatam/plans/:id/overview`**
   - Disertakan pada `today.reflection` dan setiap item `schedules[].reflection`.
2. **`GET /api/v1/tracker/khatam/plans/:id/schedules`**
   - Disertakan pada setiap item schedule di response list paginasi.
3. **`GET /api/v1/tracker/khatam/plans/active`**
   - Disertakan pada `currentSchedule.reflection`.

**Struktur Objek `reflection`:**

```json
{
  "id": "uuid-reflection",
  "scheduleId": "uuid-schedule",
  "feelingEmoji": "🤲",
  "feelingLabel": "Tenang & Bersyukur",
  "encryptedContent": "<base64_ciphertext>",
  "encryptionIv": "<base64_iv>",
  "createdAt": "2026-09-24T12:30:00Z"
}
```

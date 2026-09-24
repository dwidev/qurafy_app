# Schedule Reflections (Sesi Curhat E2E Encrypted) Implementation Roadmap

**Referensi Dokumen:**
- `docs/reflections.md` (PRD & Spesifikasi Fitur)
- `docs/api-contract.md` (§3.12 Complete Schedule, §3.3 Active Plan, §3.8 Plan Schedules, §3.2 Plan Overview)
- `docs/design-system.md` (Design Tokens, Palette, Overlays, Typography)
- `docs/flutter-clean-architecture.md` (Layer Rules & Standards)

**Skema Kriptografi:** **Opsi 1** (Master 256-bit Key per `userId` di Secure Storage + Unique Random 12-byte IV per record dengan `AES-256-GCM`).

---

## 1. Arsitektur Kriptografi (E2E Encryption - Opsi 1)

```
[User Input Teks Curhat di FeelAfterReadOverlay (Step 2)]
          │
          ▼
[ReflectionCipherService]
  ├── Ambil / Generate Master Key 256-bit (CSPRNG) dari flutter_secure_storage: key_alias = `reflection_master_key_${userId}`
  ├── Generate Unique Random Nonce/IV 12-byte (CSPRNG) per catatan curhat
  └── Enkripsi: AES-256-GCM(plainText, masterKey, iv) ──► ciphertext (Base64) & iv (Base64)
          │
          ▼
[Kirim Payload ke API]
  └── POST /api/v1/tracker/khatam/schedules/:id/complete
      {
        "reflection": {
          "feelingEmoji": "🤲",
          "feelingLabel": "Tenang & Bersyukur",
          "encryptedContent": "<base64_ciphertext>",
          "encryptionIv": "<base64_iv>"
        }
      }
          │
          ▼
[Fetch History Rencana Perjalanan / Schedules Overview]
  └── GET .../schedules or .../overview
      Mobile menerima { feelingEmoji, feelingLabel, encryptedContent, encryptionIv }
      1. Tampilkan ReflectionBadge di card timeline rencana perjalanan yang telah completed.
      2. Dekripsi teks lokal via ReflectionCipherService.decrypt(...) saat detail schedule dibuka.
```

---

## 2. File Structure Checklist

```
lib/
├── core/
│   └── security/
│       └── reflection_cipher_service.dart      # Interface & Implementasi AES-256-GCM + SecureStorage Key
├── features/khatam/
│   ├── presentation/
│   │   ├── widgets/
│   │   │   ├── feel_after_read_overlay.dart     # 2-Step overlay: Emoji grid -> slide ke form curhat E2E
│   │   │   ├── reflection_badge.dart            # Mood chip di card riwayat rencana perjalanan (timeline)
│   │   │   └── plan_timeline_list.dart          # Update: render ReflectionBadge pada schedule completed
│   │   └── bloc/
│   │       ├── khatam_plan/                     # Handle complete schedule event with reflection
│   │       └── today_schedule/                  # Update state today schedule with reflection
│   ├── domain/
│   │   ├── entities/
│   │   │   ├── schedule_reflection.dart         # Aggregate Reflection Domain Entity
│   │   │   └── khatam_schedule.dart             # Update: tambah field `reflection`
│   │   └── usecases/
│   │       ├── complete_schedule_use_case.dart  # Update: terima parameter reflection terenkripsi
│   │       └── decrypt_reflection_use_case.dart # UseCase dekripsi teks reflection
│   └── data/
│       ├── models/
│       │   ├── schedule_reflection_model.dart   # JSON DTO mapper (fromJson, toJson, toDomain)
│       │   ├── requests/
│       │   │   ├── complete_schedule_request_model.dart # Update: nested ReflectionRequestModel
│       │   │   └── reflection_request_model.dart        # DTO request reflection
│       │   ├── khatam_schedule_model.dart       # Update: parse nested reflection
│       │   └── complete_schedule_result_model.dart # Update: parse reflection result
│       ├── datasources/
│       │   └── khatam_remote_data_source.dart   # Pass request DTO ke API
│       └── repositories/
│           └── khatam_repository_impl.dart      # Map entity <-> model
```

---

## 3. Detail Roadmap Fase Implementasi

### Fase 1: UI Components & Reflection Input Overlay
- [x] Update `FeelAfterReadOverlay` (`lib/features/khatam/presentation/widgets/feel_after_read_overlay.dart`):
  - Step 1: 3x3 Grid pilihan mood emoji & label.
  - Step 2: Slide transition ke form input teks refleksi / curhat opsional (max 500 karakter + counter + lock notice).
  - Aksi tombol: "Simpan & Selesai" dan "Lewati Catatan".
  - Model callback: `FeelAfterReadResult(feeling, reflectionText)`.
- [x] Buat `ReflectionBadge` (`lib/features/khatam/presentation/widgets/reflection_badge.dart`):
  - Chip ringkas mood emoji + label khusus untuk card riwayat rencana perjalanan (`PlanTimelineList`).
- [x] Update `PlanTimelineList` untuk menampilkan `ReflectionBadge` pada schedule yang memiliki refleksi.

---

### Fase 2: Core Cryptography Service & Key Management
- [x] Tambahkan package kriptografi terstandar (`cryptography: ^2.9.0`).
- [x] Buat `lib/core/security/reflection_cipher_service.dart`:
  - `Future<List<int>> getOrCreateMasterKey(String userId)`: baca `reflection_master_key_${userId}` dari `FlutterSecureStorage`. Jika belum ada, buat 32-byte CSPRNG bytes dan simpan.
  - `Future<EncryptedReflectionPayload> encrypt({required String plainText, required String userId})`:
    - Generate 12-byte random IV/nonce.
    - Jalankan AES-256-GCM.
    - Return `encryptedContent` (Base64) & `encryptionIv` (Base64).
  - `Future<String> decrypt({required String encryptedContentBase64, required String encryptionIvBase64, required String userId})`:
    - Decode Base64 ciphertext & IV.
    - Decrypt menggunakan master key user.
    - Return plain UTF-8 string.
- [x] Registrasi `@LazySingleton` di Injectable DI (`lib/core/di/injection.config.dart`).
- [x] Unit Test `test/core/security/reflection_cipher_service_test.dart` (4/4 tests passed).

---

### Fase 3: Domain Layer
- [x] Buat Entity `lib/features/khatam/domain/entities/schedule_reflection.dart`:
  - Fields: `id`, `scheduleId`, `feelingEmoji`, `feelingLabel`, `encryptedContent`, `encryptionIv`, `createdAt`.
- [x] Update Entity `lib/features/khatam/domain/entities/khatam_schedule.dart`:
  - Tambahkan property opsional `ScheduleReflection? reflection`.
- [x] Update Entity `lib/features/khatam/domain/entities/complete_schedule_result.dart`:
  - Tambahkan property opsional `ScheduleReflection? reflection`.
- [x] Update Params `CompleteScheduleParams` di `khatam_repository.dart` untuk memuat parameter `ScheduleReflection? reflection`.
- [x] Buat UseCase `lib/features/khatam/domain/usecases/decrypt_reflection_use_case.dart`.
- [x] Unit Test `test/features/khatam/domain/usecases/decrypt_reflection_use_case_test.dart` (2/2 tests passed).

---

### Fase 4: Data Layer & API Mapping
- [ ] Buat `lib/features/khatam/data/models/requests/reflection_request_model.dart`:
  - Fields: `feelingEmoji`, `feelingLabel`, `encryptedContent`, `encryptionIv`.
  - Method: `toJson()`.
- [ ] Update `lib/features/khatam/data/models/requests/complete_schedule_request_model.dart`:
  - Tambahkan field opsional `ReflectionRequestModel? reflection`.
- [ ] Buat `lib/features/khatam/data/models/schedule_reflection_model.dart`:
  - `fromJson(Map<String, dynamic> json)`, `toJson()`, `toDomain()`.
- [ ] Update `lib/features/khatam/data/models/khatam_schedule_model.dart` dan `complete_schedule_result_model.dart` untuk deserialize `reflection`.
- [ ] Update `KhatamRemoteDataSource` dan `KhatamRepositoryImpl` sesuai API contract `docs/api-contract.md` §3.12.

---

### Fase 5: Presentation & BLoC Integration
- [ ] Update `TodayScheduleBloc` / `KhatamPlanBloc`:
  - Event `CompleteScheduleEvent` menerima data refleksi terenkripsi.
  - Alur enkripsi via `ReflectionCipherService` sebelum dispatch request.
  - Update state dengan `CompleteScheduleResult` yang memuat `reflection`.
- [ ] Hubungkan `KhatamReaderPage` & `PhysicalTimerPage` dengan result dari `FeelAfterReadOverlay`.

---

### Fase 6: Verification & Testing
- [ ] Unit Test Cryptography (enkripsi/dekripsi loop, random IV uniqueness).
- [ ] Unit Test Data Serialization (JSON parse/encode `reflection`).
- [ ] BLoC Test `TodayScheduleBloc` (complete schedule with reflection).
- [ ] Run `dart format lib test`.

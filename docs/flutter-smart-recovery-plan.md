# Flutter Implementation Plan: Smart Recovery & Missed Schedule

Dokumen ini adalah panduan teknis implementasi di Flutter berdasarkan kontrak terbaru di `docs/api-contract.md` dan panduan `docs/smart-recovery.md`.

---

## 1. Scope & Flow Perubahan UI

1. **Home Screen (`lib/features/home/presentation/pages/home_page.dart`)**:
   - Deteksi kondisi terkunci: `progress.hasMissedSchedule == true` atau `currentSchedule.isLocked == true`.
   - **Today Card**:
     - Visual terkunci: Badge status "Perlu Penyesuaian" / icon lock.
     - Menonaktifkan navigasi langsung ke Reader Screen.
     - CTA berubah menjadi tombol **"Sesuaikan Jadwal"** (membuka `RecoveryPlanSheet`).
   - **Streak Display**: Menampilkan `0 Hari` saat streak terputus.

2. **Khatam Plan Detail Screen (`lib/features/khatam/presentation/pages/khatam_plan_page.dart`)**:
   - Jika `hasMissedSchedule == true` / `today.isLocked == true`:
     - Sembunyikan menu/tombol *Edit Plan* di App Bar untuk mencegah modifikasi metadata saat status out-of-sync.
     - Tampilkan Banner Peringatan di atas timeline: *"Ada jadwal tilawah yang terlewat. Sesuaikan jadwalmu agar target khatam tetap tercapai."*
     - Tombol aksi utama pada card hari ini / sticky CTA menjadi **"Sesuaikan Jadwal"**.

3. **Recovery Bottom Sheet (`lib/features/khatam/presentation/widgets/recovery_plan_sheet.dart`)**:
   - Modal bottom sheet khusus alur Smart Recovery:
     - Menampilkan posisi bacaan aktual terakhir (`last_read_position`).
     - Menghitung rekomendasi tanggal baru: `newTargetDate = targetDate + missedDaysCount`.
     - Pilihan penyesuaian:
       - **Porsi Tetap Santai (Rekomendasi)**: Mengundurkan `targetDate` sesuai jumlah hari yang terlewat.
       - **Target Tetap**: Mempertahankan `targetDate` dengan porsi harian disesuaikan naik.
       - **Pilih Tanggal Manual**: Date picker kustom.
     - Konfirmasi memicu `RegenerateKhatamPlanEvent(planId: planId, targetDate: newTargetDate)`.
     - Setelah sukses: refresh state overview/active plan, unlock card hari ini, tampilkan feedback sukses.

---

## 2. File yang Dimodifikasi & Dibuat

### 2.1 Domain Layer
- `lib/features/khatam/domain/entities/khatam_progress.dart`:
  - Tambah properti `final bool hasMissedSchedule;` (default `false`).
  - Tambah properti `final int missedDaysCount;` (default `0`).
  - Update `copyWith` dan `props`.
- `lib/features/khatam/domain/entities/khatam_schedule.dart`:
  - Tambah properti `final bool isLocked;` (default `false`).
  - Tambah properti `final String? lockReason;`.
  - Update `copyWith` dan `props`.
- `lib/features/khatam/domain/entities/khatam_overview.dart`:
  - Propagasi `hasMissedSchedule`, `missedDaysCount`, `isLocked`, `lockReason`.

### 2.2 Data Layer
- `lib/features/khatam/data/models/khatam_progress_model.dart`:
  - Parsing `hasMissedSchedule: json['hasMissedSchedule'] as bool? ?? false`.
  - Parsing `missedDaysCount: json['missedDaysCount'] as int? ?? 0`.
  - Serialisasi `toJson()`.
- `lib/features/khatam/data/models/khatam_schedule_model.dart`:
  - Parsing `isLocked: json['isLocked'] as bool? ?? false`.
  - Parsing `lockReason: json['lockReason'] as String?`.
  - Serialisasi `toJson()`.
- `lib/features/khatam/data/models/khatam_overview_model.dart`:
  - Sesuaikan pemetaan model agregat dari respons `today` dan `progress`.

### 2.3 Presentation Layer
- `lib/features/khatam/presentation/widgets/recovery_plan_sheet.dart` *(File Baru)*:
  - Bottom sheet interaktif untuk review target date baru dan dispatch regenerate event.
- `lib/features/home/presentation/widgets/quick_reading_card.dart` / `home_page.dart`:
  - Penanganan state `isLocked` dan trigger `RecoveryPlanSheet`.
- `lib/features/khatam/presentation/pages/khatam_plan_page.dart`:
  - Sembunyikan aksi *Edit Plan* saat `hasMissedSchedule == true`.
  - Tambahkan banner warning recovery dan handle trigger bottom sheet.

---

## 3. Checklist Validasi & Testing

- [ ] Unit test mapper/model deserialisasi `hasMissedSchedule`, `missedDaysCount`, `isLocked`, `lockReason`.
- [ ] Unit test BLoC (`khatam_plan_bloc_test.dart`) saat menangani state locked dan trigger regenerate.
- [ ] UI test / Golden test untuk visual lock state dan `RecoveryPlanSheet`.
- [ ] Format kode: `dart format lib test`.

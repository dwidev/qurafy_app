# Roadmap Implementasi: Smart Recovery & Mode Jeda — Free vs Pro (Mobile)

Roadmap ini menerjemahkan **keputusan produk terbaru** ke langkah kerja konkret di
aplikasi Flutter. Sumber kebenaran kontrak: `docs/api-contract.md` §3.6
(Regenerate) & §3.13 (Pause).

> **Perubahan keputusan (2026-09-28) — menggantikan**
> `docs/smart-recover-free-vs-pro.md`:
>
> 1. **Smart Recovery kini FREE untuk semua paket, tanpa kuota.** Tidak ada
>    gating Free/Pro. `422 SMART_RECOVERY_LIMIT_EXCEEDED` dan feature key
>    `unlimited_recovery` **dihapus** dari kontrak (§3.6, §9.1.1).
> 2. **Kuota Mode Jeda naik.** Free: maksimal **5 hari/jeda** (dari 3),
>    **2 kali/rencana** (tetap), total pergeseran **10 hari** (dari 6). Pro tetap
>    tanpa kuota produk (§3.13).

Prinsip yang tetap mengikat:

- **Penegakan kuota selalu di server.** Batas di klien murni untuk UX.
- **`operation` wajib** pada setiap request regenerate (`smart_recovery` |
  `target_change`); nilai tak dikenal ditolak `400 INVALID_REQUEST`.
- `smartRecoveryCount` / `lastSmartRecoveryAt` tetap dikirim server sebagai
  **telemetri** saja — bukan dasar gating.

---

## 1. Status Akhir (hasil akhir audit)

| Butir | Kondisi akhir |
| ----- | ------------- |
| Field `operation` pada regenerate | ✅ Dikirim (`RegenerateOperation`, `RegeneratePlanRequestModel`) |
| Gating kuota Smart Recovery (Free/Pro) | ✅ **Dihapus** — tidak ada kuota, tidak ada flag |
| `422 SMART_RECOVERY_LIMIT_EXCEEDED` ditangani | ✅ **Dihapus** — 422 ini tidak ada lagi di kontrak |
| `FeatureKeys.unlimitedRecovery` | ✅ **Dihapus** (tidak ada di §9.1.1) |
| Widget/label kuota recovery | ✅ **Dihapus** (`RecoveryQuotaHint`, `RecoveryQuotaCalculator`, state khusus) |
| `smartRecoveryCount` / `lastSmartRecoveryAt` | ✅ Diparse di entity/model sebagai telemetri |
| Kuota Mode Jeda Free | ✅ **5 hari/jeda, 2x/rencana, total 10 hari** |
| Label paket Free & Pro di katalog | ✅ Disesuaikan (recovery tidak lagi sebagai pembeda) |

---

## 2. Fase Kerja (selesai)

### Fase A — Bersihkan gating Smart Recovery

- [x] Hapus `RecoveryQuotaCalculator`, `RecoveryQuotaHint`, dan tesnya.
- [x] Hapus state `KhatamPlanRecoveryLimitReached` dari `khatam_plan_state.dart`.
- [x] `KhatamPlanBloc._onRegeneratePlan`: apa pun failure-nya → `KhatamPlanError`
      generik; tidak ada lagi cabang `SMART_RECOVERY_LIMIT_EXCEEDED`.
- [x] `RecoveryPlanSheet`: hapus dialog kuota, hint, import entitlement.
- [x] Hapus `FeatureKeys.unlimitedRecovery`.
- [x] Pertahankan `smartRecoveryCount` / `lastSmartRecoveryAt` sebagai telemetri.

### Fase B — Kuota Mode Jeda 5/2/10

- [x] `_PauseQuota` di `pause_plan_sheet.dart`: `maxDaysPerPause = 5`,
      `maxTotalShiftDays = 10` (jumlah tetap 2).
- [x] Label katalog: `free_plan_card.dart` (jeda 5 hari) & `subscription_plan_card.dart`
      (recovery keluar dari daftar pembeda Pro).
- [x] Copy kuota dinamis di sheet sudah mengikuti konstanta baru.

### Fase C — Tes & QA

- [x] Update tes BLoC: hapus asumsi kuota; tegaskan `operation` terkirim dan
      tidak ada pesan Pro pada kegagalan.
- [x] `dart format lib test` → `flutter analyze` → `flutter test`.

### Fase D — Dokumentasi

- [x] Tandai `docs/smart-recover-free-vs-pro.md` sebagai **SUPERSEDED**.
- [x] Perbarui angka jeda di `docs/mode-jeda.md`, `docs/design-system.md`,
      `docs/subscription-feature.md`, `docs/qurafy-pro-next-features.md`,
      `docs/qurafy-subscription-strategy.md`, `docs/backend-subscription-next-features-spec.md`.
- [x] Selaraskan butir Smart Recovery di `docs/roadmap.md` §8.2.

---

## 3. File yang Disentuh

**Dihapus**

- `lib/features/khatam/domain/utils/recovery_quota_calculator.dart`
- `lib/features/khatam/presentation/widgets/recovery_quota_hint.dart`
- `test/features/khatam/domain/recovery_quota_calculator_test.dart`

**Diubah**

- `lib/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart`
- `lib/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart`
- `lib/features/khatam/presentation/widgets/recovery_plan_sheet.dart`
- `lib/features/khatam/presentation/widgets/pause_plan_sheet.dart`
- `lib/features/subscription/presentation/widgets/free_plan_card.dart`
- `lib/features/subscription/presentation/widgets/subscription_plan_card.dart`
- `lib/core/constants/feature_keys.dart`
- `test/features/khatam/presentation/bloc/khatam_plan_bloc_test.dart`
- `docs/smart-recover-free-vs-pro.md`
- `docs/mode-jeda.md`, `docs/design-system.md`, `docs/subscription-feature.md`,
  `docs/qurafy-pro-next-features.md`, `docs/qurafy-subscription-strategy.md`,
  `docs/backend-subscription-next-features-spec.md`, `docs/roadmap.md`

**Dibuat**

- `docs/smart-recovery-free-vs-pro-roadmap.md` (dokumen ini)

---

## 4. Definisi Selesai

- [x] Tidak ada lagi referensi ke `unlimited_recovery` atau kuota Smart Recovery.
- [x] Regenerate selalu membawa `operation`; pembukaan gembok missed → `smart_recovery`,
      ubah target biasa → `target_change`.
- [x] Tidak ada pesan/CTA Pro pada kegagalan regenerate.
- [x] Kuota Mode Jeda Free = 5 hari/jeda, 2x, total 10 hari (klien & copy).
- [x] `flutter analyze` bersih; tes relevan lulus.

### Catatan penyelesaian (2026-09-28)

- `flutter analyze lib test` → **No issues found**.
- `flutter test test/features/khatam/presentation/bloc/khatam_plan_bloc_test.dart
  test/features/subscription` → **All tests passed (22)**.
- 4 kegagalan di `test/features/khatam/presentation/pages/create_plan_page_test.dart`
  **sudah ada sebelum perubahan ini** dan di luar cakupan.

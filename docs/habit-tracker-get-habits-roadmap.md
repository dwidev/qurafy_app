# Roadmap: Integrasi `GET /api/v1/habits` (Habit Tracker)

**Status:** Diimplementasikan untuk endpoint baca (`GET /api/v1/habits`) + kartu habit Home.
**Sumber kontrak:** `docs/api-contract.md` §12 (Habit Tracker), khusus §12.1.
**Arsitektur acuan:** `AGENTS.md` §2, `docs/flutter-clean-architecture.md`.
**Pola rujukan:** `features/reminders/` (read model + BLoC + cache) dan `features/notification/`.

> Cakupan dokumen ini: **satu endpoint baca** — `GET /api/v1/habits` (§12.1) yang
> mengembalikan daftar habit **dan** checklist sholat hari ini dalam satu response.
> Endpoint tulis (§12.2–§12.7) di luar cakupan; lihat §7.

---

## 1. Kondisi kode saat ini (fakta)

| Komponen | Lokasi | Status |
| --- | --- | --- |
| Entity `Habit` | `lib/features/habit_tracker/domain/entities/habit.dart` | Ada, tapi **belum 1:1** dengan wire shape |
| Template habit | `lib/features/habit_tracker/domain/habit_templates.dart` | Ada — copy lokal, tidak dipakai server |
| Halaman habit | `lib/features/habit_tracker/presentation/pages/habit_tracker_page.dart` | **Stateful lokal**, data seed / `emptyState`, tanpa BLoC |
| Halaman buat habit | `.../pages/create_habit_page.dart` | UI saja, menyimpan ke list lokal |
| Widget | `.../widgets/*` | Ada dan dipakai ulang di fase UI |
| Route | `core/router/app_router.dart` → `/habits` | Ada |
| Kartu habit di Home | `home/presentation/pages/home_page.dart` (~baris 227) | **Hardcoded** `const [DashboardHabitItem, ...]`, belum ke API |
| Data layer habit | — | **Belum ada** (datasource, model, repo, usecase) |
| BLoC habit | — | **Belum ada** |
| `X-Timezone` | `core/network/timezone_interceptor.dart` | Otomatis di semua request ✅ |

**Kesimpulan:** lapisan presentation sudah matang, lapisan domain/data belum ada.
Pekerjaan inti = menambah `data/` + `domain/repository` + `usecases` + `bloc`, lalu
mengganti state lokal di halaman dengan state BLoC.

---

## 2. Bentuk response yang harus dipetakan (§12.1)

```
data
├── prayers
│   ├── date, total, doneCount
│   └── items[] { prayerKey, title, iconKey, done }   ← selalu tepat 5, urut subuh→isya
└── habits[]
    ├── id, title, iconKey, category, mode
    ├── scheduleLabel, target, targetUnit
    ├── isPinned, source, status, streak, doneToday
    └── entries[] { date: YYYY-MM-DD, value }          ← urut menurun, dalam rentang from–to
```

Query param: `status=active|archived` (default `active`), `from` (default awal bulan
lalu), `to` (default hari ini), rentang maksimal **366 hari**.

---

## 3. Keputusan kunci (jangan diubah tanpa diskusi)

1. **Checklist sholat bukan habit.** Server tidak punya habit `category: "prayer"`.
   `prayers.items[]` dipetakan ke `Habit` sementara dengan `isPrayer: true`,
   `id = prayerKey`, `mode = done`, agar widget `PrayerChecklist` yang ada tetap dipakai.
   Tidak disimpan ke `habits[]` dan tidak memakai `category` dari server.
2. **`streak` dibaca dari server, bukan dihitung lokal.** `Habit.streakAsOf()` yang
   sekarang ada dipakai hanya untuk data seed; setelah integrasi, angka streak di UI
   berasal dari field `streak` response (§12.1 menghitungnya sebagai agregasi SQL).
3. **`doneToday` adalah sumber kebenaran hari ini.** Jangan menyimpulkan dari
   `entries` + jam device; server yang menentukan batas hari lewat `X-Timezone`.
4. **`entries` → representasi domain.** `completedDates` diisi dari `entries` bila
   `mode == done`; `progressPerDay` diisi untuk `mode == increment`. `value == 0`
   tidak pernah dikirim server (baris dihapus), jadi tidak ada entri nol palsu.
5. **Tidak ada gating Free/Pro.** §12 menyatakan fitur gratis; jangan tambahkan
   pemeriksaan entitlement.
6. **Read-only dulu.** Halaman tetap boleh mencentang di UI, tetapi perubahan harus
   dibatalkan/di-reload sampai endpoint tulis diimplementasikan (§7). Jangan
   menyimpan state selesai secara optimistis ke server (AGENTS.md §4.5).
7. **Home memakai `HomeBloc`, bukan `HabitTrackerBloc`.** Home sudah memuat plan dan
   grup sendiri; menambah habit di sana menjaga satu layar = satu sumber data dan
   menghindari request ganda. `/habits` tetap punya `HabitTrackerBloc` sendiri.

---

## 4. Roadmap bertahap

### Tahap 1 — Domain: entity & repository contract

- [ ] Perluas `Habit` agar mendukung wire shape tanpa merusak widget:
      tambah `source`, `status`, `streak`, `doneToday`; `category` & `mode` tetap enum.
- [ ] Tambah entity `PrayerChecklist` + `PrayerItem` (`prayerKey`, `title`, `iconKey`, `done`)
      dan `HabitDay` (pembungkus `prayers` + `habits` untuk satu response).
- [ ] Buat `domain/repositories/habit_repository.dart`:
      `Future<HabitDay> getHabits({HabitStatus status, DateTime? from, DateTime? to})`.
- [ ] Tambah `HabitStatus { active, archived }` dengan `wireValue`.

**Gate:** `dart analyze` bersih; tidak ada import Flutter/Dio di `domain/`.

### Tahap 2 — Data: model, datasource, repository impl

- [ ] `data/models/habit_model.dart` — `fromJson` mengikuti §12.1 **persis**
      (camelCase, tanpa fallback key karangan).
- [ ] `data/models/prayer_checklist_model.dart` (termasuk `items[]`).
- [ ] `data/models/habit_day_model.dart` — parser `data.prayers` + `data.habits`.
- [ ] `data/datasources/habit_remote_data_source.dart` (`@LazySingleton`) —
      `GET ApiEndpoints.habits` dengan query `status`, `from`, `to`.
- [ ] Tambah `ApiEndpoints.habits` di `core/constants/api_endpoints.dart`.
- [ ] `data/repositories/habit_repository_impl.dart` (`@LazySingleton(as: HabitRepository)`) —
      murni map model → entity, tanpa cache state di datasource.
- [ ] Jalankan `dart run build_runner build --delete-conflicting-outputs`.

**Gate:** response contoh §12.1 ter-parse menjadi `HabitDay`; tanggal `from`/`to`
dikirim `YYYY-MM-DD` dan default mengikuti kontrak (bukan dihitung ulang di UI).

### Tahap 3 — UseCase & BLoC

- [ ] `domain/usecases/get_habits_use_case.dart` (`@injectable`, `processCall`).
- [ ] `presentation/bloc/habit_tracker_bloc.dart` + `_event.dart` + `_state.dart`
      (`@injectable`, `flutter_bloc` + `equatable`):
      event `LoadHabits`, `RefreshHabits`, `ChangeStatusFilter`;
      state `initial | loading | success(HabitDay) | failure(Failure)`.
- [ ] Error ditangani lewat `BaseUseCase`/`processCall` — tidak ada `try/catch` di UI.

**Gate:** BLoC terdaftar di DI; state `success` membawa `prayers` + `habits` asli.

### Tahap 4 — Sambungkan halaman

- [ ] Ganti `_seedHabits`/`emptyState` di `habit_tracker_page.dart` dengan
      `BlocBuilder<HabitTrackerBloc, HabitTrackerState>`.
- [ ] Dispatch `LoadHabits` di `initState` (atau `BlocProvider` + `..add`).
- [ ] Petakan `PrayerChecklist` → `PrayerChecklist` widget (tanpa ubah desain).
- [ ] **Nonaktifkan centang tulis** selama §12.4/§12.7 belum ada: checkbox tampil
      sebagai status baca saja (disabled), bukan menyimpan state lokal. Menyimpan
      selesai tanpa konfirmasi server melanggar `AGENTS.md` §4.5.
- [ ] Skeleton/empty state: pakai widget yang sudah ada; jangan bikin komponen baru
      bila `core/widgets/` sudah punya padanannya.
- [ ] Pull-to-refresh → `RefreshHabits`.

**Gate:** membuka `/habits` menampilkan data server; tidak ada seed data di build
selain untuk test.

### Tahap 4b — Home: kartu habit ikut data asli

Saat ini `home_page.dart` mengirim `const [DashboardHabitItem(...), ...]` (4 item
hardcoded) ke `DashboardShortcutCards`. Kartu itu belum pernah menyentuh API.

- [ ] Tambah `habits` (atau `habitPreview`) ke `HomeLoaded` di
      `home/presentation/bloc/home_state.dart`; muat lewat `GetHabitsUseCase`
      bersama plan/grup di `HomeBloc`.
- [ ] Di `home_page.dart`, ganti list `const` dengan hasil map dari entity habit:
      ambil **sholat yang belum selesai + maksimal 3 habit lain** (urutan sudah dari
      server: `isPinned` dulu), cukup `title`, `iconKey`, `doneToday`.
- [ ] Pindahkan pemetaan `iconKey` → `IconData` dari
      `habit_tracker/presentation/widgets/habit_icon.dart` ke `core/design_system/`
      (dipakai 2 fitur → wajib di `core/`, `AGENTS.md` §2.3). `HabitIcon` dan Home
      sama-sama memakainya.
- [ ] Home tidak membuat `HabitTrackerBloc` sendiri — cukup `HomeBloc`, supaya satu
      layar satu sumber data dan tidak ada request ganda saat Home dibuka.
- [ ] Saat daftar kosong: sembunyikan isi habit di `DashboardShortcutCards`
      (perilaku `habits.isNotEmpty` sudah ada) — jangan tampilkan kartu kosong.
- [ ] Tetap `onHabitTap` → `/habits`.

**Gate:** kartu habit di Home menampilkan habit hari ini dari server (bukan data
contoh), konsisten dengan status di layar `/habits`, tanpa import widget lintas fitur.

### Tahap 5 — Test & verifikasi

- [ ] Unit test model: parse response §12.1 (prayers 5 item, entries menurun, `doneToday`).
- [ ] Unit test mapping: `mode done` → `completedDates`; `mode increment` → `progressPerDay`;
      `prayers` → `Habit(isPrayer: true)` tanpa masuk daftar habit biasa.
- [ ] BLoC test: emit loading → success; error → failure.
- [ ] `dart format lib test` → `flutter analyze` → `flutter test`.

**Gate:** semua tes lulus, tidak ada warning analyzer.

---

## 5. Pemetaan field (kontrak → domain)

| Kontrak §12.1 | Domain | Catatan |
| --- | --- | --- |
| `habits[].id` | `Habit.id` | UUID |
| `title` | `title` | — |
| `iconKey` | `iconKey` | allowlist Lucide, sudah ada `HabitIcon.of()` |
| `category` | `HabitCategory` | server tidak pernah kirim `prayer` |
| `mode` | `HabitMode` | `done` / `increment` |
| `scheduleLabel` | `scheduleLabel` | teks bebas |
| `target` / `targetUnit` | `target` / `targetUnit` | `null` untuk `done` |
| `isPinned` | `isPinned` | urutan sudah dari server (pin desc, createdAt) |
| `source` | `source` | baru; `manual` / `derived_tilawah` |
| `status` | `status` | baru; `active` / `archived` |
| `streak` | `streak` | baru; jangan dihitung lokal |
| `doneToday` | `doneToday` | baru; sumber kebenaran hari ini |
| `entries[]` | `completedDates` / `progressPerDay` | menurut `mode` |
| `prayers.items[]` | `Habit(isPrayer: true)` | id = `prayerKey`, mode `done` |
| `prayers.doneCount` / `total` | header widget | bisa dipakai langsung |

**Urutan tampil:** response sudah terurut; jangan sort ulang di UI kecuali memisahkan
`isPrayer` (sholat di atas, seperti sekarang).

---

## 6. Risiko & mitigasi

| Risiko | Mitigasi |
| --- | --- |
| `Habit` dipakai banyak widget — menambah field bisa memecah constructor | Semua field baru diberi default; `copyWith` diperluas seperlunya. |
| `streakAsOf()` lokal berbeda dengan server | Setelah integrasi, UI memakai `streak` dari server; helper lokal hanya untuk template/seed. |
| Habit `derived_tilawah` (dari aktivitas baca) membingungkan | Tampilkan read-only (ikon/badge), jangan izinkan edit sampai §12.3 diimplementasikan. |
| Rentang `from`/`to` default 366 hari bisa berat | Pakai default kontrak (awal bulan lalu → hari ini); riwayat panjang lewat §12.5 nanti. |
| Pengguna mengira centang sudah tersimpan | Checkbox read-only sampai endpoint tulis ada; beri label halus "segera hadir" bila perlu, tanpa komponen baru. |

---

## 7. Di luar cakupan (fase berikutnya)

Endpoint tulis dan riwayat sengaja belum dikerjakan di roadmap ini:

- §12.2 `POST /habits` — buat habit (idempoten via `requestId`).
- §12.3 `PATCH /habits/:id` — ubah/arsipkan (`derived_tilawah` read-only).
- §12.4 `PUT /habits/:id/entries/:date` — set progres absolut (ganti centang lokal).
- §12.5 `GET /habits/:id/entries` — riwayat berpaginasi (>366 hari).
- §12.6–§12.7 — checklist sholat per tanggal & tandai/batalkan sholat.

Urutan yang disarankan setelah GET: §12.4 → §12.7 (dua aksi paling sering) → §12.2 →
§12.3 → §12.5.

---

## 8. Kriteria penerimaan

- [ ] `/habits` menampilkan checklist sholat (tepat 5, urut subuh→isya) + habit dari server.
- [ ] Kartu habit di Home menampilkan data server yang sama, bukan list `const`.
- [ ] Pemetaan `iconKey` → ikon tinggal di satu tempat (`core/design_system/`), dipakai Home dan `/habits`.
- [ ] `doneToday`, `streak`, dan progres increment berasal dari response, bukan hitungan UI.
- [ ] `prayers` tidak tercampur ke daftar habit biasa.
- [ ] Ganti filter `active`/`archived` memuat ulang data lewat usecase.
- [ ] Tidak ada pemanggilan usecase langsung dari widget (AGENTS.md §2.5).
- [ ] `dart format`, `flutter analyze`, `flutter test` hijau.
- [ ] Tidak ada warna/gaya baru di luar `docs/design-system.md`.

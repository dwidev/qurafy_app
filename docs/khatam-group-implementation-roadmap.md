# Khatam Bareng (Group Khatam) — Implementation Roadmap (Flutter Client)

**Wire contract:** `docs/api-contract.md` §3.20 (17 endpoint, model data §3.20.0).
**Spec produk & business rule:** `docs/features/khatam-group.md` (mode Estafet saja), `docs/khatam-group-ui.md` §2 (aturan tampilan yang mengikat).
**Status:** API backend **READY**. ✅ **Diimplementasikan** (Phase 1–4 tuntas): jalur dummy (`GroupDummyData`, `MyGroupCubit`, `GroupDetailCubit`, `debug_state_page`) sudah dihapus dari produksi, diganti repository/use case nyata + BLoC per layar. Ringkasan bukti: `dart analyze lib` bersih, `flutter test test/features/khatam_group` **59/59 hijau** (domain + model + BLoC), mencakup 18 endpoint §3.20.
**Target feature dir:** `lib/features/khatam_group/`.
**Arsitektur:** Clean Architecture per-feature · BLoC + Injectable DI (`AGENTS.md` §2).

---

## 0. Kondisi saat ini (starting point)

Yang **sudah ada** dan **dipakai ulang apa adanya** (bukan ditulis ulang):

| Lapisan                 | Sudah ada                                                                                                                      | Catatan                                                                                                                                                                                                     |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `domain/entities/`      | `KhatamGroup`, `KhatamGroupMember`, `KhatamRelaySlot`, `KhatamGroupAnalytics`, `KhatamBersamaToday`                            | Sudah `Equatable`, sudah punya getter turunan (`visibleProgress`, `holderLabel`, `initials`, `daysRemaining`, `totalVersesRead`, `surahsTouched`). **Entity tetap dipertahankan** — model DTO menyesuaikan. |
| `presentation/pages/`   | 12 layar (home, detail, rotation board, analytics, history, history detail, invite, privacy, settings, create, scan QR, debug) | **Semua sudah dirutekan** di `core/router/app_router.dart` (`khatamGroupDetailPath`, `khatamGroupHistoryPath`, dst). Tidak ada layar baru yang perlu dibuat.                                                |
| `presentation/widgets/` | 10 widget (`group_detail_view`, `group_lobby_view`, dll)                                                                       | Konsumen entity domain. Tidak berubah bila entity tak berubah.                                                                                                                                              |
| `presentation/cubit/`   | `MyGroupCubit`, `GroupDetailCubit`, `GroupDummyData` (1349 baris)                                                              | **Ini yang diganti.** Cubit lokal + dummy → BLoC + repository.                                                                                                                                              |

Yang **belum ada** (harus dibuat): `domain/repositories/`, `domain/usecases/`, `data/datasources/`, `data/models/`, `data/repositories/`, dan BLoC per layar.

**Perubahan entity yang wajib (breaking dari kontrak §3.20.0):**

1. **`VersePosition` object** — kontrak mengirim posisi sebagai objek `start`/`end` (`{surah, verse, surahNameId, surahNameArabic, juz, page}`). Entity lama `KhatamRelaySlot` masih field datar (`startSurah`, `startVerse`, `endSurah`, `endVerse`, `startPage`, `endPage`, `startJuz`). Buat entity `VersePosition` + migrasikan `KhatamRelaySlot` dan `KhatamReadingDetail` memakai objek itu (`docs/features/khatam-group.md` §6 menandai ini sebagai perubahan kontrak internal BE).
2. **`KhatamRelaySlot` + `RelayStatus.open`?** — kontrak memakai `isOpenForRelay` (bukan status). Status persisted tetap `scheduled`/`running`/`done`/`missed`. `KhatamReadingStatus.open` hanya muncul di analytics `MemberReading.status`.
3. **`GroupAnalytics` sub-objek** — `contributions` dan `memberDetails` sudah ada, tapi `MemberReading` (`KhatamReadingDetail`) perlu `start`/`end` objek + `timeRange` wajib.

---

## 1. Pemetaan endpoint → use case → layar (sumber tunggal)

Setiap endpoint §3.20 dipetakan ke **satu** use case, dipakai oleh **satu atau lebih** layar. Ini daftar kerja lengkap; fase di §2 hanyalah urutan eksekusinya.

| #   | Endpoint (§3.20)                              | Use case                       | Layar pengguna (kode)                               | Model DTO utama                                                                       |
| --- | --------------------------------------------- | ------------------------------ | --------------------------------------------------- | ------------------------------------------------------------------------------------- |
| 1   | `GET /groups/me`                              | `GetMyGroupUseCase`            | Tab Bareng (`khatam_group_home_page`)               | `GroupModel` (nullable)                                                               |
| 2   | `POST /groups`                                | `CreateGroupUseCase`           | Sheet buat grup (`create_group_page`)               | `CreateGroupRequestModel` → `GroupModel`                                              |
| 3   | `GET /groups/{id}`                            | `GetGroupDetailUseCase`        | Detail (`group_detail_view`), lobby                 | `GroupDetailModel` (`group`+`members`+`relaySlots`+`openRelaySlots`+`openRelayCount`) |
| 4   | `GET /groups/{id}/relay-slots`                | `GetGroupRelaySlotsUseCase`    | Papan giliran (`khatam_group_rotation_board_page`)  | `RelaySlotPageModel` (paginated)                                                      |
| 5   | `POST /groups/{id}/start`                     | `StartGroupUseCase`            | Lobby host (`group_lobby_view`)                     | `GroupModel`                                                                          |
| 6   | `POST /groups/{id}/relay-slots/{slotId}/take` | `TakeRelaySlotUseCase`         | Detail + papan giliran                              | `RelaySlotModel`                                                                      |
| 7   | `GET /groups/{id}/invite`                     | `GetGroupInviteUseCase`        | Kelola undangan (`khatam_group_manage_invite_page`) | `GroupInviteModel`                                                                    |
| 8   | `POST /groups/{id}/invite/close`              | `CloseGroupInviteUseCase`      | Kelola undangan                                     | `GroupInviteModel`                                                                    |
| 9   | `POST /groups/{id}/invite/reopen`             | `ReopenGroupInviteUseCase`     | Kelola undangan                                     | `GroupInviteModel`                                                                    |
| 10  | `POST /groups/join`                           | `JoinGroupUseCase`             | Gabung (`scan_qr_page`, `join_by_code_dialog`)      | `JoinGroupRequestModel` → `JoinGroupResultModel` (`group`+`portionsRecalculated`)     |
| 11  | `PATCH /groups/{id}`                          | `UpdateGroupUseCase`           | Pengaturan grup (`khatam_group_settings_page`)      | `UpdateGroupRequestModel` → `GroupModel`                                              |
| 12  | `PUT /groups/{id}/privacy`                    | `SetGroupConsentUseCase`       | Privasi (`khatam_group_privacy_page`)               | `GroupConsentModel` (`visibilityOn`)                                                  |
| 13  | `DELETE /groups/{id}/membership`              | `LeaveGroupUseCase`            | Gerbang keluar grup di Detail                       | — (`204`)                                                                             |
| 14  | `POST /groups/{id}/restore`                   | `RestoreGroupUseCase`          | Detail grup arsip                                   | `GroupModel`                                                                          |
| 15  | `GET /groups/user-search`                     | `SearchGroupUsersUseCase`      | Buat grup (undang manual)                           | `List<GroupUserModel>`                                                                |
| 16  | `GET /groups/{id}/analytics`                  | `GetGroupAnalyticsUseCase`     | Analitik grup (`group_analytics_page`)              | `GroupAnalyticsModel`                                                                 |
| 17  | `GET /groups/history`                         | `GetGroupHistoryUseCase`       | Riwayat (`group_history_page`)                      | `List<GroupArchiveSummaryModel>`                                                      |
| 18  | `GET /groups/history/{id}`                    | `GetGroupHistoryDetailUseCase` | Detail riwayat (`group_history_detail_page`)        | `GroupHistoryDetailModel` (`group`+`members`+`summary`)                               |

> **Catatan #5 (start):** `422 GROUP_EMPTY` adalah `ServerFailure` dengan `code` terpetakan; UI menampilkan pesan dari server, bukan pesan generik.
> **Catatan #6 (take):** sukses → update state lokal dari respons `take` tanpa reload; `409 RELAY_SLOT_ALREADY_TAKEN` → reload Detail/papan + snackbar netral "Giliran diambil. Sekarang milikmu." (`khatam-group-ui.md` §7).
> **Catatan #10 (join):** `data.portionsRecalculated:true` → snackbar netral "Pembagian porsi diperbarui." **tanpa push**. `422 PAUSE_QUOTA_EXCEEDED` → tampilkan pesan server apa adanya + tawarkan pilihan "Tetap jalan".

---

## 2. Phase-by-Phase Roadmap

Setiap fase mandiri dan bisa diverifikasi sendiri (`flutter analyze` + test hijau) sebelum lanjut.

### Phase 1 — Domain Layer (pure Dart) & Migrasi Entity `VersePosition`

Tidak menyentuh jaringan. Menyiapkan kontrak domain yang akan dipenuhi model DTO.

- [x] Buat entity `VersePosition` (`domain/entities/verse_position.dart`): `surah`, `verse`, `surahNameId`, `surahNameArabic`, `juz?`, `page?` + `Equatable`.
- [x] Migrasi `KhatamRelaySlot`: ganti field datar `startSurah…startJuz` → `VersePosition? start` / `VersePosition? end`; tambah `int? verseCount`, `bool isHidden`, `bool isOpenForRelay` (sudah ada sebagian). Pertahankan getter `holderLabel`.
- [x] Migrasi `KhatamReadingDetail`: pakai `VersePosition? start`/`end`; `timeRange` tetap `String` (boleh `""`).
- [x] Sesuaikan getter turunan yang bergantung field datar (`KhatamGroupAnalytics.surahsTouched`, `KhatamMemberDetail`) agar membaca `reading.start?.surah` / `end?.surah`.
- [x] Tambah entity ringkasan arsip: `KhatamGroupArchiveSummary` (`group`, `status`, `portionsDone`, `portionsTotal`, `memberCount`) + enum status (`active`/`completed`/`left`/`archived`) dengan label UI (`khatam-group.md` §5.1).
- [x] Tambah entity `GroupInvite` (`code`, `inviteLink`, `isClosed`, `closedAt?`, `validUntil`) dan `GroupUser` (`id`, `name`).
- [x] Buat interface `KhatamGroupRepository` (`domain/repositories/khatam_group_repository.dart`) dengan **satu method per baris tabel §1** (return `Future<...>` murni, bukan `Either`).
- [x] Buat seluruh use case (§1) di `domain/usecases/` sebagai `@injectable`, override `@protected Future<T> processCall(Params params)` mengikuti pola `core/usecase/usecase.dart`.
- [x] Tambah test unit migrasi entity (khususnya `VersePosition` mapping + `surahsTouched` lintas surah) di `test/features/khatam_group/domain/`.

**Verifikasi:** `flutter analyze` bersih; test domain hijau; tidak ada lagi pembacaan `startSurah` dkk di luar entity.

---

### Phase 2 — Data Layer: DTO + RemoteDataSource + RepositoryImpl

- [x] Tambah konstanta endpoint di `core/constants/api_endpoints.dart` (satu blok `// Khatam Groups`): `groupsMe`, `groups`, `groupDetail(id)`, `groupRelaySlots(id)`, `groupStart(id)`, `groupRelaySlotTake(id, slotId)`, `groupInvite(id)`, `groupInviteClose(id)`, `groupInviteReopen(id)`, `groupsJoin`, `groupUpdate(id)` (PATCH), `groupPrivacy(id)`, `groupMembership(id)`, `groupRestore(id)`, `groupsUserSearch`, `groupAnalytics(id)`, `groupsHistory`, `groupHistoryDetail(id)`.
- [x] Buat model DTO (`data/models/`) **strict camelCase, tanpa fallback key** (`migration-api-contract-roadmap.md` §1):
  - `verse_position_model.dart`
  - `group_model.dart`
  - `group_member_model.dart`
  - `relay_slot_model.dart` (+ status enum mapping)
  - `group_detail_model.dart` (`group`, `members`, `relaySlots`, `openRelaySlots`, `openRelayCount`)
  - `relay_slot_page_model.dart` (parse `raw['data']` + `raw['pagination']`)
  - `group_invite_model.dart`
  - `group_member_contribution_model.dart`, `member_reading_model.dart`, `member_detail_model.dart`, `slot_breakdown_model.dart`, `progress_point_model.dart`, `group_analytics_model.dart`
  - `group_archive_summary_model.dart`, `group_history_detail_model.dart`
  - `group_user_model.dart`
- [x] Buat DTO request di `data/models/requests/` (semua mutation — `AGENTS.md` §2.6): `create_group_request_model.dart`, `join_group_request_model.dart`, `update_group_request_model.dart`, `group_consent_request_model.dart`. Masing-masing `fromDomain(params)` + `toJson()`.
- [x] `KhatamGroupRemoteDataSource` + `...Impl` (`@LazySingleton(as: ...)`) — **pure HTTP I/O**, envelope unwrapping `raw['data']` mengikuti tipe (objek vs array vs paginated), mengikuti pola `KhatamRemoteDataSourceImpl`.
- [x] `KhatamGroupRepositoryImpl` (`@LazySingleton(as: KhatamGroupRepository)`) merapikan DTO → entity domain.
- [x] `dart run build_runner build --delete-conflicting-outputs` untuk registrasi DI GetIt.
- [x] Test model: `test/features/khatam_group/data/models/*_test.dart` memakai contoh JSON dari `api-contract.md` §3.20 sebagai fixture (termasuk `progressPercent:null` dan `openRelaySlots`).

**Verifikasi:** setiap `fromJson` lulus test dengan payload contoh kontrak; `flutter analyze` bersih.

---

### Phase 3 — Presentation: BLoC menggantikan Cubit dummy

Ganti `MyGroupCubit` dan `GroupDetailCubit` dengan BLoC `@injectable` yang memanggil use case. Bentuk state harus bisa menampung **loading / empty / loaded / failure** (`khatam-group-ui.md` §3).

- [x] **`MyGroupBloc`** (`presentation/bloc/my_group/`) — event: `LoadMyGroup`, `RefreshMyGroup`, `CreateGroup`, `JoinGroup`, `LeaveGroup`; state: `MyGroupLoading`, `MyGroupEmpty`, `MyGroupLoaded(group)`, `MyGroupFailure(message, code)`. Memakai `GetMyGroupUseCase`, `CreateGroupUseCase`, `JoinGroupUseCase`, `LeaveGroupUseCase`.
- [x] **`GroupDetailBloc`** (`presentation/bloc/group_detail/`) — event: `LoadGroupDetail`, `RefreshGroupDetail`, `StartGroup`, `TakeRelaySlot`, `StopInvite`, `ReopenInvite`, `RenameGroup`, `ChangeTargetDate`, `SetConsent`, `RestoreGroup`; state membawa `group`, `members`, `relaySlots`, `openRelaySlots`, `openRelayCount`, `visibilityOn`.
  - `TakeRelaySlot` sukses → reload Detail; error `RELAY_SLOT_ALREADY_TAKEN` → reload + emit pesan netral; error lain → `Failure`.
- [x] **`GroupRotationBoardBloc`** (`presentation/bloc/rotation_board/`) — event: `LoadRelaySlots(page, limit, status, date)`, `LoadMore`, `TakeRelaySlot`; state: daftar + `pagination` + filter aktif.
- [x] **`GroupAnalyticsBloc`** — `LoadGroupAnalytics(groupId)`.
- [x] **`GroupHistoryBloc`** — `LoadGroupHistory`, dan `GroupHistoryDetailBloc` — `LoadGroupHistoryDetail(groupId)`.
- [x] **`ManageInviteBloc`** — `LoadInvite`, `CloseInvite`, `ReopenInvite`.
- [x] **`UserSearchBloc`** (dipakai layar buat grup) — `SearchUsers(q, excludeIds)` dengan debounce; kueri kosong → state "ajak mengetik", bukan seluruh direktori.
- [x] Sediakan state `Failure` dengan `code` supaya UI memetakan `GROUP_FULL`, `INVITE_CLOSED`, `PAUSE_QUOTA_EXCEEDED`, dll ke copy yang benar (`khatam-group-ui.md` §5), bukan satu pesan generik.

**Aturan keras:** UI (`pages/`, `widgets/`) **hanya** dispatch event & konsumsi state lewat `BlocBuilder`/`BlocListener`. Dilarang memanggil use case langsung (`AGENTS.md` §2.5).

**Verifikasi:** setiap layar punya 4 keadaan (loading skeleton, kosong, isi, error + retry); tak ada `GroupDummyData` yang tersisa di jalur produksi.

---

### Phase 4 — Wiring UI ke BLoC (per layar, 1 file = 1 layar)

Mengganti pembacaan `context.read<MyGroupCubit>()`/`GroupDetailCubit` (`khatam_group_home_page`, `group_detail_view`, `group_lobby_view`, `khatam_group_rotation_board_page`, `group_analytics_page`, `group_history_page`, `group_history_detail_page`, `khatam_group_manage_invite_page`, `create_group_page`, `scan_qr_page`, `khatam_group_privacy_page`, `khatam_group_settings_page`) dengan `BlocProvider` + `BlocBuilder`.

- [x] Daftarkan BLoC lewat `BlocProvider` di tiap route (`core/router/app_router.dart`) atau di level widget — `groupId` sebagai parameter constructor BLoC.
- [x] `create_group_page`: form → `CreateGroupEvent`; `mode` **hanya** `estafet` (kontrak §3.20.2; mode `bersama` ditunda). Simpan `timezone` perangkat saat kirim.
- [x] `scan_qr_page` / `join_by_code_dialog`: → `JoinGroupEvent(code, personalPlanAction)`; tangani 4 keadaan gagal (`INVITE_CODE_NOT_FOUND`, `GROUP_FULL`, `INVITE_CLOSED`, `PAUSE_QUOTA_EXCEEDED`).
- [x] `group_lobby_view` (host): tombol Start → `StartGroupEvent`; `422 GROUP_EMPTY` tampilkan pesan server.
- [x] `group_detail_view`: hero "giliranku", daftar anggota (tanpa peringkat, tanpa consent → "Tersembunyi"), bilah "Bagian terbuka" (`openRelaySlots` + badge `openRelayCount`), saring porsi terbuka dari "Giliran berikutnya".
- [x] `khatam_group_privacy_page`: sakelar → `SetConsentEvent(visibilityOn)` → `PUT /privacy`.
- [x] Gerbang keluar grup: dialog konfirmasi (wording dari kode `group_detail_view.dart`) → `LeaveGroupEvent` → kembali ke tab Bareng (`MyGroupEmpty`).
- [x] Hapus `debug_state_page.dart` & pemilih skenario dari jalur produksi (boleh dipertahankan di balik `kDebugMode`/feature flag bila masih berguna untuk demo).

**Verifikasi:** tiap layar jalan terhadap backend nyata; tak ada lagi import `group_dummy_data.dart` di `pages/`/`widgets/` produksi. `dart format lib test` + `flutter analyze`.

---

### Phase 5 — Aturan bisnis, gating & polish

- [x] **Consent (aturan mutlak):** `visibleProgress = hasConsent ? progressPercent : null`. Anggota tanpa consent → UI "Tersembunyi"; di analytics `readings: []` + angka `0`. Verifikasi klien tak pernah menampilkan `0` untuk tersembunyi.
- [x] **Tanpa peringkat:** tidak ada sorting/urutan anggota yang menyiratkan siapa lebih rajin, di semua layar termasuk analitik & riwayat (`khatam-group-ui.md` §2.1, §2.3).
- [x] **Host gating (`BR-GROUP-7`):** tombol "Buat grup"/host action membaca entitlement `group_khatam_host` dari `GET /me/entitlements` (`FeatureKeys.groupKhatamHost`) — Free ≤ 1 grup, Pro multi-grup. Server tetap sumber kebenaran; `422 GROUP_HOST_LIMIT_EXCEEDED` dipetakan ke pesan + ajakan Pro.
- [x] **Host-only actions** (`start`, invite manage, `PATCH /groups/{id}`) hanya tampil bila `group.isHost`.
- [x] **Konten pribadi tak bocor:** pastikan tak ada refleksi/catatan tadabbur/alasan jeda yang pernah dirender di layar grup (kontrak tak mengirimnya; klien tak boleh mengharapkannya).
- [x] **Timezone:** kirim `X-Timezone` (interceptor sudah ada: `core/network/timezone_interceptor.dart`) agar status porsi & label tanggal konsisten.
- [x] Tangani error jaringan di semua layar: pesan + tombol "Coba lagi"; daftar yang sudah tampil dipertahankan.

---

### Phase 6 — Testing & Quality Gate

- [x] Unit test domain: `VersePosition` mapping, `surahsTouched` lintas surah, `daysRemaining`, `holderLabel` (4 keadaan: terbuka / belum dipegang / tersembunyi / ada pemegang).
- [x] Unit test BLoC: `MyGroupBloc` (empty→loaded, create, join, leave), `GroupDetailBloc` (take relay sukses & `RELAY_SLOT_ALREADY_TAKEN`), `GroupRotationBoardBloc` (pagination), `GroupAnalyticsBloc`.
- [x] Model test memakai fixture persis dari `api-contract.md` §3.20 (envelope + `pagination` di §3.20.4).
- [x] `flutter test test/features/khatam_group` hijau (59/59). _(Suite penuh punya 4 kegagalan pre-existing di fitur `khatam` personal, bukan dari pekerjaan ini.)_
- [x] `dart format lib test` lalu `flutter analyze` bersih.
- [ ] Checklist penerimaan `docs/features/khatam-group.md` §7 diverifikasi dari sisi klien (owner: backend, tapi klien memakai fixture yang sama).

---

## 3. Kriteria selesai (definition of done)

- [x] Semua 18 endpoint §3.20 punya use case + repository method + DTO dengan test.
- [x] Tak ada `GroupDummyData` di jalur produksi; cubit dummy (`MyGroupCubit`, `GroupDetailCubit`) dihapus atau dipensiunkan.
- [x] Setiap layar Khatam Bareng punya 4 keadaan (loading, kosong, isi, error) dan memetakan kode error §3.20.17 ke copy yang benar.
- [x] Aturan "tanpa peringkat" + "consent menentukan angka" terpenuhi di UI **dan** di pemetaan model.
- [x] `dart format` · `flutter analyze` (lib bersih) · `flutter test test/features/khatam_group` (59/59) hijau. _Catatan: 4 kegagalan `test/features/khatam/.../create_plan_page_test.dart` sudah ada di HEAD sebelum perubahan ini (fitur `khatam` personal, di luar scope)._

---

## 4. Yang belum bisa dikerjakan (blocked / ditunda)

- **Mode `bersama`:** kontrak §3.20 & spec §10 sengaja menunda — UI mode Bersama belum disusun ulang. Jangan buat endpoint/entity mode Bersama sampai `api-contract.md` §3.20 memuat `targetRange` + `bersamaToday`/`bersamaAggregate`. `POST /groups` dengan `mode != estafet` → tampilkan `422 GROUP_MODE_UNSUPPORTED`.
- **Deep link `https://qurafy.site/join/<code>`:** butuh konfigurasi universal link/App Link (iOS/Android). Ditangani terpisah dari roadmap API ini; sampai siap, jalur tempel-kode (`scan_qr_page`/`join_by_code_dialog`) sudah cukup.
- **Field turunan klien** (`latestPercent`, `deltaPercent`, `totalVersesRead`, `surahsTouched`, `daysRemaining`, `visibleProgress`, `holderLabel`, `initials`) **tidak** ada di wire — sudah dihitung di entity; jangan tambahkan field ini ke DTO.

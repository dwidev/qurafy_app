# Roadmap — Sinkronisasi Kontrak API Khatam Bareng & Analitik Grup

**Sumber kebenaran:** `docs/api-contract.md` (uncommitted, perubahan terbaru).
**Status:** roadmap — **belum commit** sampai seluruh fitur selesai & diverifikasi.
**Lingkup:** menutup gap antara kontrak API terbaru (§3.20, §3.20.14) dengan implementasi Flutter di `lib/features/khatam_group/`.

> Setiap fitur dikerjakan **end-to-end** (data → state → UI) sebagai satu unit yang bisa diuji mandiri, bukan per lapisan arsitektur.

---

## Ringkasan Perubahan Kontrak

Perubahan terbaru di `docs/api-contract.md` seluruhnya berada di domain **Khatam Bareng / Group Khatam**:

1. **Endpoint baru** `POST /groups/{groupId}/relay-slots/regenerate` (§3.20.6b) — host membangun ulang papan giliran "besok ke depan" dengan anggota aktif terkini.
2. **Endpoint baru** `GET /groups/{groupId}/analytics/relay/{userId}` (§3.20.14) — rincian bacaan satu anggota.
3. **Semantik `progressPercent`** (`GroupMember`, §3.20.0): kini `hasConsent:true` ATAU host ATAU **`isMe:true`** — baris milik sendiri tak pernah `null`.
4. **Semantik `member`/`isHidden`** (`RelaySlot`, §3.20.0): porsi `done` yang pemegangnya sudah keluar selalu menampilkan identitas (host & non-host).
5. **Perluasan `GroupAnalytics`** (§3.20.0 & §3.20.14):
   - `prayerDistribution` → **detik** per jendela sholat + `primeTimeWindow` + `totalSeconds`.
   - `weeklyActivity` → bentuk **`WeeklyActivityGroup`** (`weekRange`, `totalDurationMinutes`, `bars[7]`).
   - `calendar` → **`GroupCalendar`** (`month`, `year`, `monthLabel`, `totalDurationMinutes`, `activeDays`, `calendar[]`).
6. **`MemberReading.status`** menghapus nilai `open` dari union (kini `done|running|scheduled|missed`).

---

## Fitur 1 — "Bangun Ulang Papan Giliran" (host)

**Endpoint:** `POST /groups/{groupId}/relay-slots/regenerate` (§3.20.6b)

**Hasil akhir:** Host bisa menekan aksi "Bangun ulang papan giliran" di layar Detail/papan; papan masa depan disusun ulang sesuai anggota aktif, tanpa menyentuh porsi hari ini/lampau dan porsi `done`.

- [x] **Endpoint + data:** tambah `ApiEndpoints.groupRelaySlotRegenerate`, method datasource + repository + impl (return `GroupDetail` terbaru).
- [x] **Error handling:** tangani `409 RELAY_REGENERATE_BLOCKED` (parse `data.blockedSlots` → pesan jumlah porsi penghalang) + `409 GROUP_NOT_STARTED` + `403 GROUP_HOST_ONLY`.
- [x] **Use case + bloc:** `RegenerateGroupRelaySlotsUseCase` + integrasi ke bloc detail grup & bloc papan giliran (state loading/success/error).
- [x] **UI:** tombol host-only di `group_detail_view.dart` **dan** papan giliran, konfirmasi sebelum eksekusi, snackbar hasil, ikon info penjelasan "Bagian terbuka"/"Susun ulang".
- [ ] **Verifikasi:** host non-berjalan / non-host ditolak dengan pesan benar; papan tersegarkan tanpa reload manual.

---

## Fitur 2 — Rincian Bacaan Satu Anggota (Analitik)

**Endpoint:** `GET /groups/{groupId}/analytics/relay/{userId}` (§3.20.14)

**Hasil akhir:** Mengetuk kartu anggota di layar Analitik membuka detail porsi yang dipegang anggota itu (readings + kontribusi), dengan aturan consent yang benar.

- [x] **Endpoint + data:** tambah `ApiEndpoints.groupMemberRelayAnalytics`, entity + model `KhatamMemberRelayAnalytics`/`MemberRelayAnalyticsModel`, method datasource + repository + impl.
- [x] **Use case + bloc:** `GetMemberRelayAnalyticsUseCase` + `GroupMemberAnalyticsBloc`.
- [x] **UI:** navigasi dari kartu anggota di `group_analytics_page.dart` → layar `GroupMemberAnalyticsPage`; render `readings`, `portionsDone`, `portionsTaken`, `versesRead`.
- [x] **Privasi:** terapkan consent (anggota tanpa consent → `readings: []` + angka 0 bagi non-host; host & diri sendiri melihat apa adanya).
- [ ] **Verifikasi:** tap kartu menampilkan data benar; anggota tersembunyi tak bocor ke non-host.

---

## Fitur 3 — Kalender Konsistensi Grup (Analitik)

**Data:** `GroupCalendar` (§3.20.0, §3.20.14)

**Hasil akhir:** Layar Analitik menampilkan kalender bulanan dengan status tiap hari, total menit, dan jumlah hari aktif; bisa navigasi bulan (`?month=&year=`).

- [ ] **Entity + model:** `GroupCalendar` + `CalendarDay` (`date`, `dayNumber`, `status: completed|today|missed|upcoming`, `durationMinutes`).
- [ ] **Parsing:** `GroupAnalyticsModel` mem-parsing `calendar` dari wire.
- [ ] **Bloc:** `group_analytics_bloc.dart` menyimpan state kalender + dukungan ganti bulan (re-fetch dengan `month`/`year`).
- [ ] **UI:** komponen kalender bulanan + navigasi bulan + legenda status + angka `totalDurationMinutes` / `activeDays`.
- [ ] **Verifikasi:** kalender konsisten dengan `?month=&year=` yang dipilih; status hari benar.

---

## Fitur 4 — Aktivitas Mingguan Grup (Analitik)

**Data:** `WeeklyActivityGroup` (§3.20.0, §3.20.14)

**Hasil akhir:** Layar Analitik menampilkan batang Senin–Minggu (`bars[7]`) + label `weekRange` + total `totalDurationMinutes`.

- [x] **Entity + model:** `WeeklyActivityGroup` + `WeeklyBar` (`day`, `date`, `durationMinutes`, `isToday`).
- [x] **Migrasi entity:** ubah `KhatamGroupAnalytics.weeklyActivity` dari `List<GroupWeeklyActivityBar>` ke `WeeklyActivityGroup`.
- [x] **Parsing:** `GroupAnalyticsModel` mem-parsing shape baru; **hapus seed dummy** (`dummy_weekly_activity_seed.dart`).
- [x] **UI:** refactor `group_weekly_activity_card.dart` ke shape baru (batang 7 hari + ringkasan minggu).
- [x] **Verifikasi:** batang sesuai data nyata, tanpa data dummy.

---

## Fitur 5 — Distribusi Waktu Tilawah Grup (Analitik)

**Data:** `PrayerDistribution` (§3.20.0, §3.20.14)

**Hasil akhir:** Kartu "Waktu tilawah grup" menampilkan **detik** per jendela sholat + label `primeTimeWindow` + `totalSeconds`.

- [x] **Entity + model:** ubah `KhatamPrayerDistribution` ke satuan **detik** + tambah `primeTimeWindow` + `totalSeconds`.
- [x] **Parsing:** `KhatamPrayerDistributionModel` + `GroupAnalyticsModel` mem-parsing field baru; hapus `dummyPrayerDistribution()`.
- [x] **UI:** perbarui `group_prayer_time_card.dart` (tampilkan durasi detik + label jendela utama).
- [x] **Verifikasi:** angka detik & `primeTimeWindow` sesuai wire, bukan hitungan sesi.

---

## Fitur 6 — Progres Pribadi Selalu Terlihat (Privasi Roster)

**Data:** `GroupMember.progressPercent` (§3.20.0)

**Hasil akhir:** Baris anggota milik sendiri (`isMe:true`) selalu menampilkan progres, apa pun `hasConsent`-nya.

- [x] **Logika entity:** pastikan `visibleProgress` menyertakan aturan `isMe` (`hasConsent || isMe`).
- [x] **UI roster:** `group_member_tile.dart` menampilkan progres milik sendiri tanpa label "Tersembunyi".
- [x] **Verifikasi:** anggota yang menyembunyikan progres tetap melihat angkanya sendiri; anggota lain tetap melihat "Tersembunyi".

---

## Fitur 7 — Identitas Pemegang Porsi `done` (anggota keluar)

**Data:** `RelaySlot.member` / `isHidden` (§3.20.0)

**Hasil akhir:** Porsi `done` yang pemegangnya sudah keluar selalu menampilkan nama kontributornya (host & non-host), bukan "Tersembunyi".

- [x] **Verifikasi parsing:** `RelaySlotModel` sudah menyimpan `member`/`isHidden` apa adanya (pasif) — pastikan tidak dinormalkan ulang.
- [x] **UI papan:** pastikan `member == null && !isHidden` dirender "Belum dipegang", dan porsi `done` anggota keluar menampilkan nama.
- [x] **Verifikasi:** kontribusi historis tetap tampil meski pemegang tak lagi di roster.

---

## Fitur 8 — Status `MemberReading` tanpa `open`

**Data:** `MemberReading.status` (§3.20.0)

**Hasil akhir:** Status bacaan anggota memakai enum yang benar (`done|running|scheduled|missed`), tanpa nilai `open`.

- [x] **Enum:** hapus kasus `open` di `KhatamReadingStatus.fromWire` (fallback ke `scheduled`).
- [x] **Verifikasi:** parsing nilai lama tidak crash; `open` tak lagi muncul di UI.

---

## QA Akhir & Commit

- [x] **Hapus seluruh seed dummy** (`dummy_weekly_activity_seed.dart` + pemanggilan).
- [ ] **Test:** perbarui/tambah unit test untuk semua fitur di atas (parsing wire + logika privasi).
- [ ] **Integrasi:** verifikasi end-to-end terhadap backend (pastikan endpoint `regenerate` & `analytics/relay/{userId}` sudah deploy).
- [ ] **Lint:** `flutter analyze` bersih.
- [ ] **Commit:** baru setelah **semua fitur di atas beres** — commit seluruh perubahan termasuk `docs/api-contract.md` dan roadmap ini.

---

## Urutan Pengerjaan yang Disarankan

1. **Fitur 1 + 2** (endpoint baru — paling independen, jadi fondasi; kalau backend belum deploy, coding tetap jalan, hanya uji integrasi yang menunggu).
2. **Fitur 6 + 7 + 8** (privasi & enum — kecil, cepat, mengurangi risiko regresi).
3. **Fitur 3 + 4 + 5** (komponen analitik baru — paling banyak menyentuh UI & menghapus dummy).
4. **QA Akhir & Commit.**

---

## Definisi "Selesai" (Definition of Done)

- [ ] Semua 8 fitur di atas selesai end-to-end; tidak ada seed dummy tersisa.
- [ ] Endpoint `regenerate` & `analytics/relay/{userId}` terhubung penuh (datasource → repository → use case → bloc → UI).
- [ ] `GroupAnalytics` mem-parsing `calendar`, `weeklyActivity` (shape baru), `prayerDistribution` (detik).
- [ ] Aturan privasi baru (`isMe`, porsi `done` anggota keluar, status tanpa `open`) tercermin di UI.
- [ ] `flutter analyze` bersih & test lulus.
- [ ] Baru setelah semua di atas: **commit** seluruh perubahan (termasuk `docs/api-contract.md`).

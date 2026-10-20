# Roadmap: Kalender Journey (Qurafy Pro)

**Status:** Rencana implementasi — belum dikerjakan.
**Sumber:** `docs/qurafy-pro-expansion.md` §3.7 (nilai tertinggi di antara kandidat non-notifikasi).
**Terkait:** `docs/analytics-implementation-roadmap.md`, `docs/api-contract.md`, `docs/subscription-strategy.md`.

> Inti fitur: satu sumber waktu untuk seluruh perjalanan khatam — jadwal personal,
> giliran grup, status sesi, habit, dan waktu sholat — dalam satu kalender.

---

## 0. Prinsip & keputusan kunci

1. **Free vs Pro (disepakati):**
   - **Free:** tampilan **bulan** + agenda **hari ini**.
   - **Pro:** mode **minggu**, riwayat penuh, **filter**, dan **ekspor**.
2. **Entitlement dicek server-side** — bukan flag lokal yang bisa dibuka paksa.
3. **Data disusun dari endpoint yang sudah ada** (tanpa endpoint baru dulu),
   lihat §2. Bila nanti butuh agregat `GET /journey/calendar`, itu menjadi
   pekerjaan backend terpisah (fase akhir, opsional).

---

## 1. Kondisi kode saat ini (fakta, bukan asumsi)

| Komponen | Lokasi | Status |
| --- | --- | --- |
| Kalender bulanan | `lib/features/analytics/presentation/widgets/qurafy_consistency_calendar.dart` | Ada — grid 7 kolom, `CalendarDayState`, tap hari (`onDayTapped`), legenda. |
| Jadwal personal | `KhatamSchedule` (`scheduledDate`, `status`, `isPaused`, `sessions`, `reflection`) | Ada — dimuat lewat `GetPlanSchedulesUseCase` → `khatamPlanSchedules`. |
| Status sesi | `CalendarDayState` (`completed/missed/upcoming/today/paused`) | Ada — dipakai grid kalender analytics. |
| Giliran grup | `groupRelaySlots` + `groupAnalytics` | Ada — tapi bentuknya per-slot, belum dipetakan ke tanggal kalender. |
| Waktu sholat | `PrayerSchedule` (`getActivePrayerPeriod`, 5 waktu + terbit) | Ada — lokal per lokasi. |
| Habit | — | **Belum ada** (fitur §3.8, belum diimplementasikan). |
| Endpoint agregat kalender | — | **Belum ada** di backend. |

**Kesimpulan:** Kalender bulanan + jadwal personal sudah siap. Yang belum: (1) halaman
kalender penuh (bukan widget kecil), (2) mode minggu/hari, (3) lapisan penanda gabungan
(grup + sholat + habit), (4) agenda harian, (5) integrasi entitlement.

---

## 2. Strategi data (tanpa endpoint baru)

Sampai backend menyediakan `GET /journey/calendar`, data disusun client-side dari:

- **Jadwal personal** — `GetPlanSchedulesUseCase` (per rentang tanggal).
- **Giliran grup** — `groupsMe` + `groupRelaySlots` (slot punya tanggal? lihat §4.2).
- **Status sesi** — sudah ada di `KhatamSchedule.status` / `CalendarDayState`.
- **Waktu sholat** — `PrayerSchedule` lokal.

**Catatan risiko:** `groupRelaySlots` perlu diperiksa apakah tiap slot membawa tanggal
jadwal (untuk dipetakan ke hari kalender). Bila tidak, butuh endpoint/penyesuaian backend
di fase akhir.

---

## 3. Roadmap bertahap

> **Fokus utama sekarang: UI murni dulu (dummy data), tanpa usecase/repository/API.**
> Setelah tampilan disetujui, baru Tahap 5+ mengganti dummy dengan data asli.

### Tahap 1 — Kerangka halaman + kalender bulan (UI, dummy data)

**Tujuan:** layar baru full-screen yang menampilkan kalender bulan, **murni UI** —
tanpa `Bloc`, tanpa usecase, tanpa repository, tanpa API. Semua data hard-coded.

- [ ] Buat `JourneyCalendarPage` + route (`/journey/calendar`).
- [ ] Header: judul + pemilih tampilan (segmented Bulan/Minggu/Hari) — UI saja,
      Minggu/Hari tampil `coming soon` / lock Pro.
- [ ] Pakai ulang `QurafyConsistencyCalendar` dengan **dummy `CalendarDayData`**
      (status selesai/terlewat/mendatang/jeda diacak/keras untuk beberapa tanggal).
- [ ] Tap tanggal → buka agenda (lihat Tahap 2), pakai dummy.
- [ ] Pintasan "Buka Kalender" dari Beranda & Rencana (navigasi murni).

**Gate:** kalender bulan tampil dengan dummy data; tap tanggal membuka agenda; tidak
ada dependency usecase/repository yang tersentuh.

---

### Tahap 2 — Agenda harian (UI, dummy data)

**Tujuan:** bottom sheet / halaman agenda untuk satu tanggal, isi **dummy**.

- [ ] Buat `JourneyDayAgenda` (sheet atau halaman) untuk satu tanggal.
- [ ] Isi dummy: jadwal personal (target halaman, status), sesi, catatan tadabbur,
      waktu sholat (dummy), dan (opsional) giliran grup dummy.
- [ ] Susun hierarki visual: header tanggal → jadwal → sesi → refleksi → sholat.

**Gate:** agenda tampil rapi dengan dummy data; scroll aman; tombol kembali berfungsi.

---

### Tahap 3 — Mode Minggu & Hari (UI, dummy data)

**Tujuan:** tiga tampilan (Bulan/Minggu/Hari) berfungsi penuh secara visual, dummy.

- [ ] Segmented control Bulan/Minggu/Hari berfungsi (switch tampilan).
- [ ] Mode **Minggu**: deretan 7 hari + agenda ringkas tiap hari (dummy).
- [ ] Mode **Hari**: timeline satu hari kronologis (jadwal + sholat + sesi, dummy).
- [ ] Lock Pro ditandai visual saja (badge/gembok), belum cek entitlement.

**Gate:** tiga mode tampilan berfungsi visual; minggu/hari tampil badge Pro.

---

### Tahap 4 — Lapisan penanda gabungan (UI, dummy data)

**Tujuan:** grid diperkaya penanda giliran grup + habit (dummy).

- [ ] Tandai hari ber-giliran grup (ikon/badge di sel, dummy).
- [ ] Tandai habit tercapai (titik/cek di sel, dummy).
- [ ] Kategori penanda terlihat jelas (warna/ikon berbeda per jenis).

**Gate:** sel tanggal menampilkan beberapa penanda sekaligus tanpa berantakan.

---

### Tahap 5 — Sambungkan data asli (usecase/repository/API)

> Mulai dari sini baru keluar dari "UI dummy".

- [ ] Model `JourneyDay` (§4.1).
- [ ] Muat jadwal personal (`GetPlanSchedulesUseCase`) dan petakan ke kalender.
- [ ] Muat waktu sholat (`PrayerSchedule`) dan giliran grup (verifikasi field tanggal slot, §2).
- [ ] Ganti seluruh dummy dengan data asli.

**Gate:** kalender menampilkan data asli; tidak ada lagi hard-coded data.

---

### Tahap 6 — Entitlement & paywall (Free vs Pro)

**Tujuan:** terapkan batas tier.

- [ ] Feature key (mis. `journey_calendar` / reuse yang ada).
- [ ] Bulan + agenda hari ini = Free; minggu/riwayat/filter/ekspor = Pro.
- [ ] Paywall halus (sheet "Upgrade ke Pro"), bukan interstisial.
- [ ] Downgrade aman.

**Gate:** Free terkunci; Pro akses penuh; downgrade tidak hapus data.

---

### Tahap 7 — Filter & Ekspor (Pro, opsional)

- [ ] Filter kategori (personal/grup/habit).
- [ ] Ekspor rentang (Markdown/PDF) — keputusan format menyusul.

**Gate:** filter & ekspor berfungsi untuk Pro.

---

## 4. Detail implementasi per area

### 4.1 Model data baru

```
JourneyDay {
  DateTime date;
  List<KhatamSchedule> personal;   // jadwal personal hari itu
  GroupTurn? groupTurn;            // giliran grup (bila ada)
  List<HabitEntry> habits;         // kosong sampai §3.8
  PrayerSchedule? prayers;         // waktu sholat (konteks)
}
```

### 4.2 Hal yang perlu diverifikasi sebelum coding

- [ ] Apakah `RelaySlot` membawa tanggal jadwal (untuk peta giliran grup)?
- [ ] Apakah `GetPlanSchedulesUseCase` bisa filter per rentang tanggal (bukan cuma page)?
- [ ] Apakah `PrayerSchedule` tersedia per tanggal (untuk agenda masa depan/lalu)?

### 4.3 Keputusan desain UI

- Grid memakai ulang `QurafyConsistencyCalendar` — jangan duplikasi.
- Agenda harian sebagai **bottom sheet** (gaya native, seperti sheet logout/refleksi).
- Mode tampilan: segmented control di header (Bulan/Minggu/Hari).

---

## 5. Kriteria penerimaan

- [ ] Kalender bulan bisa dibuka dari Beranda & Rencana.
- [ ] Jadwal personal terpetakan benar ke tanggal (selesai/terlewat/mendatang/jeda).
- [ ] Tap tanggal → agenda harian (jadwal + sesi + refleksi + waktu sholat).
- [ ] Hari ini (agenda) bebas akses; minggu/riwayat/ekspor memicu paywall.
- [ ] Giliran grup muncul bila data slot membawa tanggal.
- [ ] Tidak ada N+1 saat membuka bulan (data dimuat sekali per rentang).
- [ ] Perilaku Free ber-akun tidak berubah (tidak ada regresi).

---

## 6. Risiko & mitigasi

| Risiko | Mitigasi |
| --- | --- |
| `groupRelaySlots` tidak membawa tanggal | Tambah field tanggal di backend (fase akhir) atau tampilkan "giliran" hanya di agenda bila tersedia. |
| `GetPlanSchedulesUseCase` tidak mendukung rentang tanggal | Muat halaman berturut sampai rentang tercakup, atau tambah query param backend. |
| Paywall terlalu agresif | Ikuti prinsip strategi: bulan + hari ini tetap Free, upsell halus. |
| Habit belum ada | Slot `habits` default kosong; integrasi menyusul setelah §3.8. |

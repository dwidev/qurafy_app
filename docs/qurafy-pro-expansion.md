# Spesifikasi: Ekspansi Qurafy Pro

**Status:** Target product/backend spec — belum diimplementasikan di client maupun backend.
**Terkait:** `docs/qurafy-subscription-strategy.md` (kebijakan paket Free/Pro kanonis), `docs/backend-subscription-next-features-spec.md` (entitlement matrix & tier rules), `docs/api-contract.md` (wire schema kanonis), `docs/notifications.md` (perilaku notifikasi saat ini).

Dokumen ini menyatukan dua kelompok usulan ekspansi Pro:

1. **Fitur non-notifikasi** (§3) — di luar daftar Pro yang sudah dipetakan strategi.
2. **Fitur notifikasi** (§4) — penggabungan dari `docs/notification-pro-expansion.md`.

---

## 1. Konvensi label

Gunakan label berikut untuk setiap item:

- **CURRENT CONTRACT:** sudah ada di kontrak sekarang; eksistensi kontrak bukan bukti server production menerapkannya.
- **TARGET CONTRACT:** policy/shape yang disetujui untuk perubahan berikutnya; implementasi masih diperlukan.
- **UNVERIFIED / NOT FOUND:** belum ada bukti implementasi pada workspace ini.

Bila ada perbedaan antara dokumen ini, `api-contract.md`, dan `backend-subscription-next-features-spec.md`, maka: keputusan bisnis mengikuti strategi subscription; perilaku server mengikuti spesifikasi backend; bentuk wire mengikuti `api-contract.md` setelah backend menyetujui dan memperbaruinya.

---

## 2. Prinsip & pilar nilai

Strategi subscription menegaskan: **Free harus tetap memberi pengalaman khatam yang utuh**, dan Pro dijual sebagai **paket dukungan konsistensi + fleksibilitas + insight + kebersamaan** — bukan paywall konten. Empat pilar nilai Pro:

1. **Fleksibilitas & ketahanan jadwal** — lebih tahan saat hidup mengganggu rutinitas.
2. **Insight & pemahaman perjalanan** — wawasan yang actionable dari data bacaan.
3. **Kebersamaan & berbagi** — merayakan progres bersama.
4. **Identitas & dukungan** — pengakuan atas kebiasaan jangka panjang.

Prinsip lintas fitur (berlaku untuk semua usulan):

1. **Entitlement selalu dicek server-side** — saat operasi dan saat penjadwalan/job, bukan hanya di client.
2. **Jangan rusak janji inti Free** — membaca Quran, active plan, sesi, Smart Recovery/jeda dasar, dan melihat arsip dasar tetap bebas.
3. **Downgrade aman** — fitur Pro mati, tapi data/hasil yang sudah dimiliki **tidak dihapus**; response menjelaskan `availableInTier=false` tanpa menghapus intent.
4. **Idempotency & timezone-local** untuk semua job/endpoint baru.
5. **Privasi dijaga** — refleksi/catatan tadabbur/alasan jeda tidak dipakai untuk targeting, sharing, atau upsell.

---

## 3. Fitur non-notifikasi (perluasan fitur yang sudah ada)

Kandidat di luar daftar Pro yang sudah dipetakan strategi. Semua item di bawah **memperluas fitur yang sudah ada di app** — bukan domain baru — dan berstatus **TARGET**.

### 3.1 Penjadwalan "hari sibuk" (perluasan Khatam Plan / Mode Jeda)

**Fitur existing:** Mode Jeda (`docs/mode-jeda.md`) menangani "berhenti total" dengan kuota; Smart Recovery menyesuaikan target setelah hari terlewat.

**Celahnya:** tidak ada cara menangani **hari tertentu yang sibuk** tanpa menghentikan plan, dan tanpa menggeser tanggal khatam.

**Solusi (Pro):** tandai hari sibuk → jadwal **disebar ulang otomatis** ke hari lain, tanggal target khatam **tetap**.

- Berbeda dari Mode Jeda: plan tetap jalan, hanya distribusi halaman harian yang berubah.

**Wire shape (TARGET):** operasi pada plan, mis.:

```jsonc
POST /api/v1/khatam/plans/{id}/rebalance
{ "busyDates": ["2026-05-02", "2026-05-03"] }
```

Response mengembalikan jadwal baru + selisih target harian; tidak menghapus sesi/riwayat yang sudah ada.

**Aturan tier:** Pro only (Free tetap pakai Smart Recovery + jeda dasar). Manfaatkan entitlement `unlimited_pause` sebagai keluarga fitur fleksibilitas.

**UI:** di halaman plan, aksi "Tandai hari sibuk" / kalender kecil; jadwal baru ditampilkan sebagai pratinjau sebelum disimpan.

**Nilai:** pendalaman pembeda Pro yang sudah ada (fleksibilitas), tanpa domain baru.

---

### 3.2 Prediksi tanggal khatam realistis (perluasan Analytics)

**Fitur existing:** `features/analytics/` sudah punya `weekly_overview`, kecepatan baca, dan riwayat.

**Celahnya:** user tak tahu "di kecepatan sekarang, kapan saya khatam?" — pertanyaan cermin dari pertanyaan inti produk.

**Solusi (Pro):** proyeksi tanggal khatam dari kecepatan baca aktual vs sisa target.

**Wire shape (TARGET):** field baru pada overview/analitik plan aktif:

```jsonc
{
  "projectedKhatamDate": "2026-05-12",
  "projectionDeltaDays": 12   // positif = lewat target, negatif = lebih cepat
}
```

**Aturan tier:** Pro (bagian dari analytics retrospektif). Free tetap melihat target tanggal & progress aktif.

**Aturan data:** jangan tampilkan proyeksi bila data tidak cukup (mis. < 3 sesi) — lebih baik kosong daripada menyesatkan.

**UI:** kartu di dashboard/analitik: "Di kecepatan sekarang, kamu khatam sekitar 12 Mei (+12 hari)".

---

### 3.3 Insight "momentum" yang actionable (perluasan Analytics)

**Fitur existing:** grafik mingguan/bulanan, `weekly_comparison_card`, konsistensi kalender.

**Celahnya:** analitik menampilkan angka, tapi belum **menyarankan tindakan**.

**Solusi (Pro):** lapisan interpretasi di atas data yang sudah ada, mis.: "kamu paling konsisten pagi hari — jadwalkan tilawah di situ" atau "kamu biasanya tertinggal akhir pekan".

**Wire shape (TARGET):** daftar insight terstruktur (teks + jenis), boleh diturunkan server dari agregat existing:

```jsonc
{ "insights": [ { "kind": "best_time", "text": "..." } ] }
```

**Aturan tier:** Pro. **Aturan privasi:** insight hanya dari metrik bacaan agregat, **bukan** isi catatan/refleksi pribadi.

**UI:** kartu "Insight" di halaman analitik, maks 2–3 insight agar tidak jadi dinding teks.

---

### 3.4 Widget / Live Activity progres harian (perluasan Reader & Dashboard)

**Fitur existing:** dashboard + "Today's Reading" + progress plan.

**Celahnya:** tidak ada pengingat **pasif** di layar utama; push mudah diabaikan, widget menempel terus.

**Solusi (Pro):** widget iOS / glance Android menampilkan progres hari ini + target halaman, dari data yang sudah ada (tanpa kontrak baru).

**Aturan tier:** Pro (fitur native premium). Data tetap dari endpoint read-only yang sudah ada.

**Nilai:** sangat selaras dengan pilar "konsistensi"; effort utamanya di sisi native, bukan backend.

---

### 3.5 Export & berbagi catatan ayat (perluasan Saved Verses)

**Fitur existing:** `features/saved_verses/` sudah punya bookmark, **catatan per ayat** (`note`), dan toggle favorit.

**Celahnya:** catatan hanya bisa dibaca di app; tidak bisa dicari, diberi tag, atau diekspor.

**Solusi (Pro):** tag/kategori catatan, pencarian, dan **export** kumpulan catatan (mis. Markdown/PDF).

**Wire shape (TARGET):** perluas bookmark dengan `tags: string[]`; endpoint export menghasilkan berkas.

**Aturan tier:** Pro untuk export & tag lanjutan; membaca/menulis catatan dasar tetap Free. **Aturan privasi:** catatan tidak ikut ke analytics/monetisasi; export hanya atas permintaan eksplisit user.

---

### 3.6 Milestone & share-card "momen" (perluasan Share Card / Archive)

**Fitur existing:** share summary archive + (rencana) share-card style untuk schedule/ayat.

**Celahnya:** belum ada perayaan **momen** — khatam selesai, streak panjang, plan tuntas.

**Solusi (Pro):** template share-card untuk milestone + statistik identitas (mis. "total ayat seumur hidup").

**Aturan tier:** Pro (bagian `share_card_styles`). Bonus kebersamaan, bukan nilai berulang utama.

---

### 3.7 Kalender Journey — halaman kalender penuh (perluasan Kalender Konsistensi)

**Fitur existing:**
- `analytics/presentation/widgets/qurafy_consistency_calendar.dart` — grid kalender bulanan (7 kolom, mulai Senin) dengan `CalendarDayState` (`completed`, `missed`, `upcoming`, `today`, `paused`) + `hasActivity`.
- `khatam/domain/entities/khatam_schedule.dart` + `KhatamArchiveDay.scheduledDate` — jadwal personal per tanggal.
- `features/khatam_group/` — giliran/piket grup, slot, riwayat grup.
- `features/prayer_time/` — `PrayerSchedule` lengkap (5 waktu + terbit, per lokasi, countdown).
- `features/reminders/` — pengingat.

**Celahnya:** kalender saat ini hanya **widget kecil di dalam tab Analytics**, isinya status konsistensi saja. Tidak ada **halaman kalender penuh** yang menjawab: *"tanggal ini saya tilawah apa? ada giliran grup? habit apa? waktu sholatnya kapan?"* Juga tidak ada tampilan minggu/hari, dan tidak bisa melihat **jadwal mendatang**.

**Solusi (Pro):** halaman **Kalender Journey** — satu sumber waktu untuk seluruh perjalanan khatam:

- **Mode bulan / minggu / hari.**
- Setiap tanggal menampilkan penanda gabungan: jadwal personal (target halaman), giliran grup, status sesi (selesai/terlewat/jeda), habit tercapai, dan catatan tadabbur.
- Tap tanggal → **agenda harian**: daftar jadwal personal + giliran grup + habit + waktu sholat sebagai konteks waktu.
- Navigasi ke **masa depan** (lihat jadwal mendatang) dan **masa lalu** (riwayat + arsip).
- Pintasan dari reader: "lihat posisi ini di kalender".

**Wire shape (TARGET):** satu endpoint agregat per rentang (hindari N+1):

```jsonc
GET /api/v1/journey/calendar?from=2026-05-01&to=2026-05-31
{
  "days": [
    {
      "date": "2026-05-02",
      "personal": { "plannedPages": 4, "sessions": 2, "status": "completed" },
      "group":    { "groupId": "g1", "onTurn": true, "slotPages": 3 },
      "habits":   [ { "habitId": "h1", "done": true } ],
      "paused": false,
      "missed": false
    }
  ]
}
```

**Aturan tier (disepakati):** **tampilan bulan + agenda hari ini = Free**; **mode minggu, riwayat penuh, filter, dan ekspor = Pro**. Alasannya: kalender memperkuat kebiasaan — mengunci seluruhnya akan melemahkan Free.

**UI:** halaman baru dari tab Beranda/Rencana; header pemilih tampilan (Bulan/Minggu/Hari); grid memakai `QurafyConsistencyCalendar` yang sudah ada, diperluas dengan lapisan penanda.

**Nilai:** paling tinggi di antara kandidat non-notifikasi — memakai **tiga fitur yang sudah ada** (kalender, jadwal, grup), menjadi layar yang dikunjungi rutin, dan menjadikan "journey" terasa nyata.

---

### 3.8 Habit Tracker (fitur baru ringan)

**Fitur existing:** sesi bacaan, streak, pengingat, bookmark + catatan ayat, `prayer_time`.

**Celahnya:** app hanya melacak bacaan. Kebiasaan **pendukung** (tadabbur 1 ayat, dzikir pagi, tilawah tambahan, sedekah) tidak tercatat — padahal itulah yang menopang konsistensi khatam.

> Ini **bukan** hafalan (domain berbeda, lihat catatan di akhir §3). Ini checklist kebiasaan sederhana.

**Solusi (Pro):**

- Habit custom: nama, ikon, dan **target frekuensi** (harian, atau N× per minggu).
- Centang harian → **streak per habit**.
- Muncul di **Kalender Journey** (§3.7) dan kartu ringkas di Home.
- **Habit turunan otomatis**: mis. "tilawah hari ini" otomatis tergores dari sesi bacaan — tidak perlu dicentang manual. Ini yang membedakannya dari to-do list biasa.
- Reminder habit opsional (memakai kanal notifikasi yang ada).

**Wire shape (TARGET):**

```jsonc
{
  "habits": [
    { "id": "h1", "label": "Tadabbur 1 ayat", "icon": "book",
      "schedule": { "type": "daily" },
      "active": true }
  ],
  "entries": [ { "habitId": "h1", "date": "2026-05-02", "done": true } ]
}
```

`schedule.type`: `daily` | `weekly` (dengan `timesPerWeek`).

**Aturan tier:** **Free = 1–2 habit dasar** (cukup merasakan); **Pro = tak terbatas + streak detail + integrasi kalender + reminder habit.**

**UI:** seksi "Kebiasaan" di Home + halaman kelola habit sederhana (tambah/ubah/arsipkan).

**Prinsip anti-guilt (wajib):** jangan ada peringatan menghukum, jangan ada streak yang "merusak reputasi", dan maksimalkan sedikit habit. Habit tracker yang menimbulkan rasa bersalah akan membuat user berhenti memakai app.

**Nilai:** kebiasaan pendukung berulang setiap hari → nilai langganan kuat; sekaligus memberi Kalender Journey isi yang lebih kaya.

---

### 3.9 Journey milestone / "khatam map" (perluasan Archive + Analytics)

**Fitur existing:** `khatam_archive_page` / `khatam_archive_detail_page`, `all_time_khatam_journey_card`, progress plan aktif.

**Celahnya:** perjalanan terasa sebagai angka persentase, bukan **peta**. Tidak ada representasi visual "sejauh mana saya di 30 juz".

**Solusi (Pro):** peta 30 juz visual:

- Juz yang sudah tuntas vs tersisa di plan aktif.
- Jejak plan yang sudah selesai (dari arsip) — "perjalanan seumur hidup".
- Bisa tap juz → lihat detail/posisi.

**Wire shape (TARGET):** turunan dari data yang sudah ada (progress plan + arsip); boleh dihitung client, tanpa endpoint baru.

**Aturan tier:** peta penuh + jejak seumur hidup = Pro; progress plan aktif tetap Free.

**Nilai:** memotivasi secara visual; murah karena tidak butuh data baru.

---

### 3.10 Tilawah terikat waktu sholat (perluasan Prayer Time + Reminders)

**Fitur existing:** `PrayerSchedule` (5 waktu + terbit, per lokasi, countdown, `getActivePrayerPeriod`), pengingat bacaan.

**Celahnya:** jadwal tilawah hanya punya satu **jam** (`sendHour`), tidak terhubung ritme sholat — padahal waktu paling natural untuk tilawah adalah **setelah sholat**.

**Solusi (Pro):** pengguna memilih **jangkar waktu sholat** (mis. "setelah Subuh", "setelah Maghrib"), dan app menurunkan jam kirim **otomatis** dari jadwal sholat lokasi pengguna (bergeser mengikuti musim).

**Wire shape (TARGET):**

```jsonc
{
  "sendHourAnchor": { "type": "prayer", "prayer": "maghrib", "offsetMinutes": 20 }
}
```

Server menerjemahkan anchor → jam kirim aktual memakai jadwal sholat user.

**Aturan tier:** Pro (turunan keluarga `reminder_custom_send_hour`). Free tetap jam default.

**Nilai:** personalisasi yang terasa "religius dan tepat", memakai data lokasi yang sudah kita punya — pembeda yang sulit ditiru reader generik.

---

### 3.11 Focus Lock terjadwal (perluasan Focus Lock)

**Fitur existing:** `features/focus_lock/` — shield aplikasi lain saat membaca (iOS Screen Time / Android overlay), config tersimpan.

**Celahnya:** focus lock hanya aktif saat user **memulainya**. Tidak ada penjadwalan.

**Solusi (Pro):** jadwalkan sesi fokus (mis. setiap hari 05.00–05.30 setelah Subuh) yang otomatis menyalakan shield dan **membuka reader**.

**Aturan tier:** Pro (fitur native premium). Free tetap bisa memakai focus lock manual.

**Nilai:** mengubah "niat membaca" jadi "terpaksa baik" secara terjadwal; menyambung dengan §3.10 (anchor waktu sholat) dan §3.8 (habit).

---

### 3.12 Rekap harian (daily wrap) — perluasan Weekly Recap

**Fitur existing:** `features/weekly_recap/` (banner mingguan + halaman detail + upsell), `weekly_recap` entitlement.

**Celahnya:** rekap hanya mingguan; momen "hari ini selesai" tidak dirayakan.

**Solusi (Pro):** kartu rekap akhir hari: halaman dibaca, habit tercapai, giliran grup besok, dan posisi plan. **Memakai ulang** pola & endpoint recap yang sudah ada (harian alih-alih mingguan).

**Aturan tier:** ringkasan harian **dasar = Free** (memperkuat kebiasaan); detail + tren = Pro.

**Nilai:** paling murah di antara semua kandidat — infrastruktur recap sudah ada.

---

### Prioritas rilis non-notifikasi

| # | Fitur | Fitur existing | Nilai | Effort | Status |
| --- | --- | --- | --- | --- | --- |
| 1 | **Kalender Journey** (§3.7) | Kalender konsistensi + jadwal + grup | Sangat tinggi | Sedang | TARGET |
| 2 | **Habit Tracker** (§3.8) | Sesi baca + streak + pengingat | Tinggi | Sedang | TARGET |
| 3 | Prediksi tanggal khatam (§3.2) | Analytics | Tinggi | Rendah–sedang | TARGET |
| 4 | **Tilawah terikat waktu sholat** (§3.10) | Prayer Time + Reminders | Tinggi | Rendah | TARGET |
| 5 | Penjadwalan "hari sibuk" (§3.1) | Khatam Plan / Mode Jeda | Sedang–tinggi | Sedang | TARGET |
| 6 | Journey milestone / khatam map (§3.9) | Archive + Analytics | Sedang–tinggi | Rendah | TARGET |
| 7 | Widget / Live Activity (§3.4) | Dashboard / Reader | Sedang–tinggi | Native (client) | TARGET |
| 8 | Focus Lock terjadwal (§3.11) | Focus Lock | Sedang | Native (client) | TARGET |
| 9 | Insight momentum (§3.3) | Analytics | Sedang | Sedang | TARGET |
| 10 | Export & tag catatan ayat (§3.5) | Saved Verses | Sedang | Sedang | TARGET |
| 11 | Rekap harian (§3.12) | Weekly Recap | Sedang | Rendah | TARGET |
| 12 | Milestone & share-card momen (§3.6) | Archive / Share Card | Sedang | Sedang | TARGET |

Rekomendasi rilis bertahap: **§3.7 → §3.8 → §3.10 → §3.2**, lalu evaluasi sisanya. Empat teratas dipilih karena memakai fitur yang sudah ada, bernilai berulang harian, dan memperkuat positioning "menjaga konsistensi khatam".

> **Ditunda (domain berbeda):** *Hafalan Al-Quran (Hifz tracker)* — sudah direncanakan di `docs/prd-mvp.md` §12 sebagai **Phase 4**, tapi butuh domain baru (spaced repetition, mode drill, potensi ASR suara) sehingga **tidak** dimasukkan ke dokumen ekspansi ini.
>
> **Ditolak:** *Multi-plan* (beberapa rencana khatam aktif paralel). Nilai jualnya sempit (orang tua/guru), effort backend sedang, dan memecah positioning inti "satu khatam fokus".

---

## 4. Fitur notifikasi

> Bagian ini adalah penggabungan dari `docs/notification-pro-expansion.md` (sudah tidak berdiri sendiri).

### 4.1 Ringkasan

Notifikasi adalah salah satu pilar "konsistensi khatam". Pembeda Pro pada notifikasi saat ini:

1. Jam kirim custom (`sendHour`).
2. Jam khusus pengingat "tertinggal" (`behindSendHour`).
3. Pengingat akhir pekan (`weekend`).
4. Pengingat ketika tertinggal (`behind`).

Usulan di bawah memperluas nilai agar lebih "asisten", bukan sekadar alarm.

### 4.2 Kandidat fitur notifikasi

| # | Fitur | Nilai | Effort backend | Status |
| --- | --- | --- | --- | --- |
| 1 | **Pengingat kedua / frekuensi harian** | Sangat tinggi | Rendah–sedang (angkat `maxPerDay`) | TARGET |
| 2 | **Countdown target khatam** | Tinggi | Sedang | TARGET |
| 3 | **Quiet hours per-hari / multi-rentang** | Sedang | Sedang | TARGET |
| 4 | **Suara/prioritas per jenis** | Rendah | Rendah | NICE-TO-HAVE |

Rekomendasi rilis: **#1 → #2**, lalu evaluasi #3–#4.

> **Catatan:** "Weekly digest" tidak dimasukkan karena **Weekly Recap sudah ada** sebagai fitur Pro in-app (`lib/features/weekly_recap/`, endpoint `GET /api/v1/recaps/weekly`, feature key `weekly_recap`, banner di Home + halaman detail). Versi **push** tidak diprioritaskan karena banner in-app sudah menutup nilai insight mingguan.

### 4.3 Pengingat kedua / frekuensi harian

`daily` mengirim **satu** push per hari pada `sendHour`. Bila terlewat, tidak ada jaring pengaman kedua sampai besok.

**Solusi:** Pro mengaktifkan **pengingat lanjutan (follow-up)** — push kedua bila bacaan hari ini belum terekam setelah jendela tertentu sejak `sendHour`. Satu `daily` + **n follow-up** dibatasi `maxPerDay`; Free tetap `maxPerDay = 1`, Pro `> 1`.

**Wire shape (TARGET):**

```jsonc
{
  "tier": "pro",
  "maxPerDay": 3,
  "sendHour": 20,
  "dailyFollowUp": {
    "enabled": true,
    "intervalMinutes": 45,   // jarak antar nudge setelah sendHour
    "maxFollowUps": 2
  }
}
```

**Aturan tier & validasi:**
- Free `dailyFollowUp.enabled=true` → `422 REMINDER_FOLLOW_UP_PRO_REQUIRED`.
- `maxFollowUps` tidak membuat total kirim melebihi `maxPerDay`.
- `intervalMinutes` dibatasi (mis. 15–180), timezone-local.
- Nudge tidak dikirim bila bacaan sudah terekam; cek `completed` atomik.
- Nudge mengikuti `quietHours` (dilewati/tertunda, bukan dobel).

**UI:** baris "Pengingat lanjutan" di seksi "Pengingat khatam" (gaya `ReminderHourTile`); Free terkunci + paywall.

### 4.4 Countdown target khatam

Tidak ada notifikasi yang menandai **mendekatnya tanggal target khatam**.

**Solusi:** dua push opsional (Pro): **H-n** ("Tinggal 7 hari menuju khatam — masih X halaman") dan **lewat target** ("Target khatammu lewat 3 hari").

**Wire shape (TARGET):**

```jsonc
{
  "khatamCountdown": {
    "enabled": true,
    "daysBefore": 7
  }
}
```

**Aturan tier:** Pro only → `422 REMINDER_KHATAM_COUNTDOWN_PRO_REQUIRED`; dihitung dari `targetDate` & posisi aktual; tidak mendorong bila sudah khatam.

**UI:** sakelar "Pengingat target khatam" + pilihan `daysBefore` (3/7/14).

### 4.5 Quiet hours per-hari / multi-rentang (TARGET)

Saat ini satu rentang berlaku tiap hari. Pro dapat: rentang berbeda per hari (mis. tenang hanya Jumat) dan/atau beberapa rentang per hari. Schema `quietHours` berubah dari objek tunggal menjadi list; migrasi backward-compatible (objek lama = satu rentang semua hari). Free tetap satu rentang.

### 4.6 Suara/prioritas per jenis (NICE-TO-HAVE)

Pro dapat memetakan bunyi/prioritas per jenis (daily = default, pencapaian = penting) pada level client; payload `kind` sudah ada. Nilai rendah, evaluasi belakangan.

---

## 5. Prinsip lintas fitur notifikasi

1. **Entitlement dicek server-side** saat update preference **dan** saat penjadwalan/job.
2. **Tidak mengirim teks privat via FCM** — hanya metrik/ringkasan.
3. **`quietHours` berlaku untuk semua push baru**, perilaku shift/lewati sama.
4. **Downgrade aman** — preferensi tersimpan tidak dihapus.
5. **Idempotency & timezone-local** untuk semua job baru.
6. **Tidak merusak perilaku existing:** `daily`, `behind`, `weekend`, `resume`, `quietHours` tetap persis.

---

## 6. Kriteria penerimaan (ringkas)

**Non-notifikasi:**
- [ ] Prediksi tanggal khatam akurat dari data terekam; **tidak ditampilkan** bila data belum cukup (< 3 sesi).
- [ ] "Hari sibuk" rebalance tanpa menggeser target akhir; tidak menghapus sesi/riwayat.
- [ ] Insight momentum hanya memakai metrik bacaan agregat, bukan isi catatan/refleksi pribadi.
- [ ] Export catatan ayat hanya atas permintaan eksplisit user; catatan dasar tetap bisa dibaca/ditulis di Free.

**Kalender Journey (§3.7):**
- [ ] Tampilan bulan + agenda hari ini dapat diakses Free; minggu/riwayat penuh/filter/ekspor memicu paywall.
- [ ] Satu endpoint agregat per rentang — tidak ada N+1 saat membuka bulan.
- [ ] Tanggal masa depan tampil sebagai jadwal (bukan "terlewat"); status jeda/terlewat konsisten dengan `CalendarDayState` yang sudah ada.

**Habit Tracker (§3.8):**
- [ ] Free maksimal 1–2 habit; Pro tak terbatas.
- [ ] Habit turunan (mis. tilawah) terisi otomatis dari sesi bacaan, tidak dobel dengan centang manual.
- [ ] Tidak ada mekanisme hukuman/guilt (no punitive streak break); entri habit tidak dipakai untuk analytics monetisasi.

**Tilawah terikat waktu sholat (§3.10) & Focus Lock terjadwal (§3.11):**
- [ ] Anchor waktu sholat berubah mengikuti musim/lokasi tanpa campur tangan user.
- [ ] Bila jadwal sholat tidak tersedia, sistem jatuh ke jam kirim default (tidak gagal diam-diam).

**Notifikasi:**
- [ ] Free: semua fitur baru tampak terkunci (gembok hijau) & aksi memicu paywall; tidak ada push Pro terkirim.
- [ ] Pro: fitur dapat diaktifkan, disimpan, dan push tiba sesuai jadwal timezone-local.
- [ ] Nudge follow-up tidak duplikat & tidak dikirim bila bacaan sudah tuntas.
- [ ] Semua push baru menghormati `quietHours` dan batas `maxPerDay`.
- [ ] `GET /reminders` tetap backward-compatible (field baru opsional).

**Lintas fitur:**
- [ ] Downgrade menonaktifkan fitur Pro tanpa menghapus data/hasil.
- [ ] Entitlement selalu dicek server-side; tidak ada flag lokal yang membuka akses.

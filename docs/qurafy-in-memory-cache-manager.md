# QurafyInMemoryCacheManager — Cache In-Memory Bersama

Desain untuk **satu class utama** cache in-memory lintas fitur. Domain boleh
menambah subclass bila butuh perilaku sendiri (mis. Quran dengan TTL default 1
jam), tetapi semua perilaku inti TTL/expiry/single-flight ada di class utama.

Dokumen ini acuan implementasi — belum ada kode yang ditulis.

---

## 1. Latar belakang

Saat ini pola cache in-memory ditulis ulang di beberapa tempat, masing-masing
dengan variasi sendiri:

| Pemakai | Implementasi lokal |
|---|---|
| `QuranCacheManager` | `Map` + `_CacheEntry(cachedAt)` + TTL 1 jam |
| `CalendarRepositoryImpl` (journey) | `Map` + `_CacheEntry(expiresAt)` + TTL 1 menit |
| `PrayerTimeRepositoryImpl` | field `_todaySchedule` + `_inFlight` (single-flight manual) |
| `AnalyticsBloc` | `Map<Params, Data>` tanpa TTL, `clear()` saat refresh |

Akibatnya:

- Logika "kapan entry basi" dan "jangan hit API dua kali" diuji dan dirawat
  berkali-kali.
- Tidak ada single-flight yang konsisten. Kasus nyata: layar habit sempat
  menampilkan skeleton 1–2 detik setelah `GET /habits` berhasil karena
  `HabitTrackerBloc` menunggu jadwal sholat yang menunggu GPS. Perbaikan cepat
  (`a32572d`) menambahkan `_inFlight` manual di repository — pola yang sama
  persis dengan yang dibutuhkan `CalendarRepositoryImpl` dan `QuranCacheManager`.
- Cache yang hidup di presentation (`AnalyticsBloc`) melanggar AGENTS §2.6:
  cache in-memory seharusnya di Repository/LocalDataSource.

`QurafyInMemoryCacheManager` menyatukan pola ini jadi satu primitive yang
teruji.

---

## 2. Manfaat

- **Satu implementasi TTL/expiry** — perilaku basi dibuang saat dibaca, diuji
  sekali, dipakai semua domain.
- **Single-flight bawaan** (`getOrLoad`) — dua pemanggil bersamaan menunggu
  satu perhitungan. Menghapus `_inFlight` manual dan mencegah hit API ganda
  (prayer, calendar, quran).
- **Baca sinkron** (`get`) — layar yang butuh data seketika dapat memakainya
  tanpa `await`, contoh habit membaca jam sholat dari cache yang diisi home.
- **Namespace per domain** — key ber-prefix (`quran:`, `calendar:`,
  `prayer:`, …) dan `clearPrefix()` untuk invalidasi tanpa menghapus domain
  lain.
- **Lebih sedikit kode baru** — domain berikutnya cukup inject manager dan
  memakai `getOrLoad`, tanpa menulis Map + entry + expiry sendiri.
- **Testable** — parameter `now` yang bisa disuntik membuat test TTL tidak
  perlu menunggu waktu nyata; satu suite men-cover seluruh perilaku.

---

## 3. Model kelas

**Satu class utama** `QurafyInMemoryCacheManager` berisi semua perilaku inti.

Subclass diizinkan hanya untuk perilaku khusus domain. Satu-satunya kebutuhan
nyata sekarang adalah `QuranCacheManager`, yang meng-override TTL default jadi 1
jam agar API-nya yang lama (`get`/`put`/`clear` tanpa argumen TTL) tetap
kompatibel:

```text
QurafyInMemoryCacheManager (utama, @lazySingleton)
└── QuranCacheManager (subclass, @lazySingleton, defaultTtl = 1 jam)
```

Domain lain (calendar, prayer, analytics) **tidak** membuat subclass; mereka
meng-inject class utama dan memakai TTL per-entry lewat `put`/`getOrLoad`.

---

## 4. Beda dengan kelas bernama mirip

| Kelas | Lokasi | Peran | Persisten? |
|---|---|---|---|
| `QurafyInMemoryCacheManager` (baru) | `lib/core/storage/` | cache response/nilai API selama sesi | tidak |
| `QuranCacheManager` (subclass) | `lib/core/services/` | cache API Quran, TTL default 1 jam | tidak |
| `QurafyCacheManager` (sudah ada) | `lib/core/storage/` | `SharedPreferences`: preferensi UI, media settings, playback history | ya (disk) |

`QurafyCacheManager` tidak berubah; kalau nanti membingungkan, rename terpisah
ke `QurafyPreferenceStore` (butuh persetujuan karena menyentuh banyak pemanggil).

---

## 5. API

```dart
@lazySingleton
class QurafyInMemoryCacheManager {
  /// Nilai untuk [key], atau `null` bila kosong atau sudah lewat TTL.
  T? get<T>(String key, {DateTime? now});

  /// Simpan [value]; [ttl] kosong memakai [defaultTtl].
  void put<T>(String key, T value, {Duration? ttl, DateTime? now});

  /// Kembalikan nilai cache, atau jalankan [load] sekali lalu simpan.
  /// Pemanggil bersamaan menunggu future yang sama. [ignoreCache] melewati
  /// pengecekan cache tapi tetap ikut single-flight.
  Future<T> getOrLoad<T>(
    String key,
    Future<T> Function() load, {
    Duration? ttl,
    DateTime? now,
    bool ignoreCache = false,
  });

  void remove(String key);

  /// Buang semua entry yang key-nya diawali [prefix].
  void clearPrefix(String prefix);

  /// Buang seluruh entry milik instance ini.
  void clear();

  /// `null` berarti entry tanpa TTL tidak pernah basi selama app berjalan.
  @protected
  Duration? get defaultTtl;
}
```

Subclass Quran:

```dart
@lazySingleton
class QuranCacheManager extends QurafyInMemoryCacheManager {
  @override
  Duration get defaultTtl => const Duration(hours: 1);

  static const Duration ttl = Duration(hours: 1); // tetap ada untuk kompatibilitas
}
```

Catatan implementasi:

- Entry basi dibuang saat dibaca (`get`/`getOrLoad`), bukan lewat timer.
- `getOrLoad` menyimpan future in-flight di peta terpisah supaya kegagalan
  `load` tidak menyisakan cache kosong atau future mati.
- `now` hanya untuk test, tidak dipakai produksi.
- `defaultTtl` di class utama `null` (tanpa kedaluwarsa); hanya subclass yang
  mengisinya (Quran: 1 jam).

---

## 6. Konvensi key

Key selalu ber-prefix domain pemilik, dipisah `:`:

| Domain | Template key | TTL |
|---|---|---|
| Quran | `quran:metadata`, `quran:mushaf:page:{page}:recitation:{rec}` | 1 jam |
| Kalender | `calendar:month:{month}:{from}:{to}`, `calendar:day:{date}` | 1 menit |
| Jadwal sholat | `prayer:schedule:{yyyy-MM-dd}` | sampai akhir hari |
| Analytics | `analytics:{period}:{params}` | 5 menit (usulan) |

Key dibangun inline di pemanggil (string satu baris), bukan lewat "key
builder" — sama seperti konvensi `docs/quran-cache-manager.md` §3.

---

## 7. Mapping pemakai

### A. Langsung pindah

| # | Pemakai | Pola sekarang | Pemetaan |
|---|---|---|---|
| 1 | `QuranCacheManager` | `Map` + `_CacheEntry(cachedAt)` + TTL 1 jam | jadi subclass; `get/put/clear` diwarisi |
| 2 | `CalendarRepositoryImpl` | `Map` + `_CacheEntry(expiresAt)`, TTL 1 menit, `clear()` saat habit entry berubah | inject class utama, `getOrLoad` + prefix `calendar:`; invalidasi pakai `clearPrefix('calendar:')` |
| 3 | `PrayerTimeRepositoryImpl` | `_todaySchedule` + `_inFlight` | inject class utama, `getOrLoad('prayer:schedule:<tanggal>')`; getter sinkron `cachedSchedule` = `get('prayer:schedule:<hari ini>')` |
| 4 | `AnalyticsBloc._cache` | `Map<Params, Data>` tanpa TTL, `clear()` saat refresh | sudah pindah: cache di `AnalyticsRepositoryImpl`, refresh lewat `forceRefresh` |

### B. Kandidat ringan (single-value, tanpa TTL)

| # | Pemakai | Pola | Catatan |
|---|---|---|---|
| 5 | `ReminderRepositoryImpl.cachedReminders` | field tunggal, invalidate saat write | cocok; pola sama dengan `cachedSchedule` |
| 6 | `NotificationRepositoryImpl.cachedUnreadCount` | field tunggal, di-update dari stream | opsional, manfaat kecil |
| 7 | `KhatamRepositoryImpl._cachedActivePlanId` | memo id plan aktif | opsional |
| 8 | `SavedVersesRepositoryImpl._statusCache` | `Map<int, SurahSavedStatus>` | opsional; aturan invalidasinya custom (jangan membuat entry parsial) |

### C. Jangan dipindah

| Pemakai | Alasan |
|---|---|
| `ReciterChapterTracksLocalDataSource` (TTL 3 jam) | persisten ke file, harus bertahan setelah app di-kill |
| `GoldPriceRepositoryImpl` (TTL 6 jam) | cache disk + fallback saat offline |
| `ResolveEntitlementUseCase` / `CachedEntitlements` | persisten per `userId` |
| `MediaSettings`, `PlaybackHistory` | sudah memakai `QurafyCacheManager` (prefs), persistensi disengaja |
| `LocationService._inFlight` | dedupe GPS, bukan cache. Tidak menyimpan hasil supaya pindah kota langsung terdeteksi |
| `QfConsistencyHeatmap` memo, `TimezoneInterceptor._cachedTimezone` | memo build/platform, bukan data API |
| `WidgetDataService` snapshot | data native widget via App Group |

---

## 8. Roadmap migrasi

Status per saat dokumen ini ditulis: **Fase 1–5 sudah diimplementasikan**, Fase 6
belum.

Aturan umum tiap fase:

- Satu fase = satu commit (`refactor(cache): …`), tidak digabung.
- Selesai hanya kalau `dart format`, `flutter analyze`, dan `flutter test` untuk
  area yang disentuh lolos.
- Perilaku aplikasi tidak berubah kecuali disebut eksplisit.
- Kalau satu fase gagal di tengah, revert commit fase itu saja; fase lain tidak
  bergantung pada urutan kecuali Fase 1.

### Fase 0 — Keputusan (tanpa kode)

- [ ] Konfirmasi model: class utama `QurafyInMemoryCacheManager` dipakai
      bersama (inject) oleh calendar/prayer/analytics; hanya `QuranCacheManager`
      yang jadi subclass.
- [ ] Setujui konvensi prefix `quran:` / `calendar:` / `prayer:` / `analytics:`.
- [ ] Setujui TTL awal per domain (lihat §6).
- [ ] Catat baseline: `flutter test` sebelum migrasi, simpan daftar test gagal
      yang sudah ada supaya tidak tertukar dengan regresi.

Keluaran: tidak ada file berubah.

### Fase 1 — Class utama + `QuranCacheManager` jadi subclass

Risiko paling kecil: perilaku Quran harus identik.

- [ ] Buat `lib/core/storage/qurafy_in_memory_cache_manager.dart`: `get`, `put`,
      `getOrLoad`, `remove`, `clearPrefix`, `clear`, `defaultTtl`, anotasi
      `@lazySingleton`.
- [ ] Ubah `lib/core/services/quran_cache_manager.dart` menjadi
      `class QuranCacheManager extends QurafyInMemoryCacheManager`, override
      `defaultTtl` = 1 jam, hapus `_entries`/`_CacheEntry` lokal. Pertahankan
      `static const ttl` karena `docs/quran-cache-manager.md` merujuknya.
- [ ] `QuranRepositoryBase.cached` belum diubah; cukup pastikan
      `get`/`put`/`clear` masih ada di subclass.
- [ ] Jalankan `dart run build_runner build --delete-conflicting-outputs` untuk
      `injection.config.dart`.
- [ ] Tes baru `test/core/storage/qurafy_in_memory_cache_manager_test.dart`:
      miss → `null`; `put` lalu `get`; entry basi dibuang; `getOrLoad` dipanggil
      sekali untuk dua pemanggil bersamaan; `load` gagal tidak menyimpan cache;
      `remove`, `clearPrefix`, `clear`.
- [ ] Tes Quran yang ada tetap lolos
      (`test/features/quran/data/repositories/…`, termasuk
      `quran_repository_chapter_tracks_test.dart`).

Kriteria selesai: Quran cache berperilaku sama, hanya sumber implementasinya
pindah.

### Fase 2 — Jadwal sholat

- [ ] `PrayerTimeRepositoryImpl` meng-inject `QurafyInMemoryCacheManager`; buang
      `_todaySchedule` dan `_inFlight`; pakai
      `getOrLoad('prayer:schedule:<yyyy-MM-dd>', …, ttl: sisa hari ini)`.
- [ ] Getter `cachedSchedule` membaca key tanggal hari ini dan tetap
      mengembalikan `null` untuk tanggal lain.
- [ ] `getPrayerSchedule()` tetap selalu menghitung dari posisi terbaru
      (tidak berubah jadi cache-first) supaya deteksi pindah kota dan
      `forceRefresh` di `PrayerTimeBloc` aman.
- [ ] Perbarui `test/features/prayer_time/data/repositories/prayer_time_repository_impl_test.dart`:
      cache kosong → terisi, tanggal lain diabaikan, dua pemanggil bersamaan =
      satu kalkulasi (sekarang lewat `getOrLoad`).
- [ ] Jalankan `test/features/habit_tracker` — `GetCachedPrayerScheduleUseCase`
      dan bloc tidak boleh berubah perilaku.

Kriteria selesai: layar habit tetap menampilkan jam dari cache home, test habit
hijau.

### Fase 3 — Kalender (journey)

- [ ] `CalendarRepositoryImpl` meng-inject `QurafyInMemoryCacheManager`; buang
      `Map` + `_CacheEntry`; `_cached` diganti `getOrLoad` dengan key
      `calendar:month:…`, `calendar:week:…`, `calendar:day:…`, `ttl` 1 menit.
- [ ] Listener `habitRepository.onHabitEntryChanged` memanggil
      `clearPrefix('calendar:')`, bukan `clear()`, supaya cache domain lain
      tidak ikut hilang.
- [ ] Tambah `test/features/journey/data/repositories/calendar_repository_impl_test.dart`:
      entry segar tidak memanggil remote, setelah TTL memanggil ulang, stream
      habit entry mengosongkan cache.
- [ ] Tes journey yang ada tetap lolos.

Kriteria selesai: perilaku kalender sama (TTL 1 menit + invalidasi), kode cache
lokal hilang.

### Fase 4 — Analytics (refactor layer dulu)

- [x] Pindahkan cache `Map<GetAnalyticsParams, AnalyticsData>` dari
      `AnalyticsBloc` ke `AnalyticsRepositoryImpl` (inject class utama, key
      `analytics:<period>:<month>:<year>:<weekOffset>:<days>:<recentLimit>`,
      TTL 5 menit).
- [x] Pull-to-refresh memakai `RefreshAnalyticsUseCase` → `forceRefresh: true`
      (single entry), bukan menghapus seluruh Map di bloc.
- [ ] Perbarui `test/features/analytics/presentation/bloc/analytics_bloc_test.dart`
      dan tambah test repository untuk hit/miss/invalidasi.
- [ ] Pastikan bloc tidak lagi menyimpan state cache sendiri.

Kriteria selesai: cache analytics hidup di data layer dan lewat class utama.

### Fase 5 — Kandidat ringan (opsional, saat file disentuh)

Kerjakan hanya kalau file terkait sedang diubah untuk alasan lain; jangan
membuat PR khusus.

- [x] `ReminderRepositoryImpl.cachedReminders` → `put`/`get` key
      `reminders:settings`, invalidasi saat write.
- [x] `NotificationRepositoryImpl.cachedUnreadCount` → `put`/`get` key
      `notification:unread`.
- [x] `KhatamRepositoryImpl._cachedActivePlanId` → key `khatam:active-plan`.
- [x] `SavedVersesRepositoryImpl._statusCache` → key `saved:status:<surah>`,
      aturan "jangan buat entry parsial" dipertahankan.

Kriteria selesai: tidak ada regresi fitur terkait, field cache lokal hilang.

### Fase 6 — Rename `QurafyCacheManager` (terpisah, butuh persetujuan)

- [ ] Rename `lib/core/storage/qurafy_cache_manager.dart` →
      `qurafy_preference_store.dart` (`QurafyPreferenceStore`), perbarui
      pemakai `media_settings_repository_impl.dart`,
      `playback_history_repository_impl.dart`, dan lainnya.
- [ ] Tidak ada perubahan perilaku; murni penamaan supaya tidak tertukar dengan
      manager in-memory.

Jangan digabung dengan fase lain.

### Definition of done (global)

- [ ] Tidak ada `Map` + `_CacheEntry` + `DateTime.now()` lokal baru di
      repository; semua lewat class utama.
- [ ] Semua key ber-prefix domain.
- [ ] `flutter analyze` bersih dan `flutter test` hijau (selain test yang sudah
      gagal di baseline Fase 0).
- [ ] Dokumen ini diperbarui kalau ada pemakai baru atau TTL berubah.

---

## 9. Risiko

- Cache bersama = satu titik kegagalan. Registry salah key (mis. lupa prefix)
  bisa membuat dua domain saling menimpa; prefix wajib.
- `getOrLoad` menyembunyikan fetch: pemanggil harus tetap bisa menerima data
  basi (TTL) dan tidak menganggap cache selalu ada.
- Semua konsumen harus sadar cache kosong saat app baru dibuka — UI wajib punya
  state "belum ada data" (contoh: skeleton jam sholat di layar habit).
- `clear()` pada instance bersama menghapus semua domain. Kalau butuh
  invalidation per domain, gunakan `clearPrefix(String prefix)`, bukan
  `clear()`.

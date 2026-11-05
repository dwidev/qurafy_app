# QuranCacheManager — In-Memory Cache untuk Quran API

Desain & spesifikasi implementasi cache in-memory untuk seluruh response API Quran
(`/api/v1/quran`). Dokumen ini jadi acuan eksekusi — belum ada kode yang ditulis.

---

## 1. Tujuan

Data Al-Qur'an bersifat **statis & read-only**: response untuk request yang sama
tidak berubah. Setiap user yang masuk ke halaman yang sama (mushaf, reader ayat,
schedule) dalam satu sesi app — tanpa pernah reopen/kill — tidak perlu hit API
lagi. Cache in-memory menyimpan response ter-parse selama **1 jam**, lalu di-clear
dan request API kembali.

Manfaat: latensi antar-halaman turun drastis (khususnya pindah halaman mushaf
yang bolak-balik), dan beban backend/Redis proxy berkurang.

**Bukan** persistent cache. Data hilang saat app di-kill — itu memang yang
diminta ("belum pernah reopen/kill app").

---

## 2. Scope — Endpoint yang Di-cache

Semua endpoint `GET` di `lib/core/constants/api_endpoints.dart` bagian
"Quran Proxy", dipetakan ke method repository `QuranRepository`:

| # | Endpoint | Method repository | Di-cache? |
|---|---|---|---|
| 2.1 | `GET /quran/metadata` | `getMetadata()` | ✅ |
| 2.2 | `GET /quran/chapters` | `getChapters()` | ✅ (dengan catatan fallback, lihat §6) |
| 2.6 | `GET /quran/recitations` | `getRecitations(language)` | ✅ |
| 2.3 | `GET /quran/chapters/:chapter/verses` | `getChapterVerses()` | ✅ |
| 2.4 | `GET /quran/juz/:juz/verses` | `getJuzVerses()` | ✅ |
| 2.5 | `GET /quran/schedules/:id/verses` | `getScheduleVerses()` | ✅ |
| 2.9 | `GET /quran/groups/:g/relay-slots/:s/verses` | `getRelaySlotVerses()` | ✅ |
| 2.10 | `GET /quran/pages/:page` | `getMushafPage()` | ✅ |
| 2.8 | `GET /quran/recitations/:id/verses/:key` | `getAyahAudioUrl()` | ⚠️ opsional (lihat §7) |

`getChapterVerseRange()` ternyata **dead code** — hanya ada di `QuranRepository`
(deklarasi) dan `QuranRepositoryImpl` (implementasi), tanpa pemanggil di
usecase/BLoC/UI. Method ini sudah **dihapus** dari kedua file tersebut (branch
`main`), jadi tidak ada hubungannya dengan cache.

---

## 3. Konvensi Key

Key dibangun dari seluruh parameter yang menentukan response. Pola umum:

```
quran:{mode}:{resource}:{id}:recitation:{recitationId}
```

Contoh user: `quran:mushaf:page:2:reciation:2` → kita pakai ejaan benar
`recitation` (bukan `reciation`).

**Normalisasi recitation.** `recitationId` bersifat nullable di repository, dan
backend memakai default `audio=7` saat tidak dikirim. Supaya key stabil untuk
response yang sebenarnya identik, `recitationId ?? 7` dipakai di key.

| Method | Template key |
|---|---|
| `getMetadata()` | `quran:metadata` |
| `getChapters()` | `quran:chapters` |
| `getRecitations(lang)` | `quran:recitations:{lang}` |
| `getChapterVerses(ch, page, rec)` | `quran:verse:chapter:{ch}:page:{page}:recitation:{rec}` |
| `getJuzVerses(juz, rec)` | `quran:verse:juz:{juz}:recitation:{rec}` |
| `getScheduleVerses(id, rec)` | `quran:verse:schedule:{id}:recitation:{rec}` |
| `getRelaySlotVerses(gid, sid, rec)` | `quran:verse:relay:{gid}:{sid}:recitation:{rec}` |
| `getMushafPage(page, rec)` | `quran:mushaf:page:{page}:recitation:{rec}` |
| `getAyahAudioUrl(rec, verseKey)` | `quran:audio:recitation:{rec}:verse:{verseKey}` |

`per_page` pada chapter verses **tidak** masuk key karena selalu tetap `20`
(hardcoded di `QuranRemoteDataSourceImpl`).

Key dibuat **inline** di tiap method repository (string satu baris) — tidak perlu
kelas "key builder" terpisah.

---

## 4. TTL & Siklus Hidup

- TTL = **1 jam** sejak entry ditulis (`cachedAt`).
- Saat `get(key)`: entry yang umurnya > TTL di-evict lalu dianggap miss → request
  API baru.
- Cache hidup dalam memori proses → otomatis kosong saat app di-kill.
- `clear()` untuk wipe total (tidak wajib dipakai di MVP; disediakan untuk
  keperluan debugging/test).

**Ambiguity "1 jam idle":** saya memakai TTL per-entry (1 jam sejak ditulis),
bukan timer "app idle" global yang menunggu 1 jam tanpa aktivitas. Ini lebih
sederhana, deterministik, dan hasilnya sama untuk kasus "kembali ke halaman yang
sama setelah lama". Kalau yang dimaksud adalah "semua cache di-clear setelah 1
jam app di-background", perlu hook lifecycle — konfirmasi dulu (§9).

---

## 5. Arsitektur (2 deliverable)

### 5.1 `QuranCacheManager` — service (1 class)

Lokasi: `lib/core/services/quran_cache_manager.dart`.

```dart
@lazySingleton
class QuranCacheManager {
  static const Duration ttl = Duration(hours: 1);

  T? get<T>(String key, {DateTime? now});
  void put<T>(String key, T value);
  void clear();
}
```

- Implementasi: `Map<String, _CacheEntry>` dengan `_CacheEntry(Object value, DateTime cachedAt)`.
- `get<T>` melakukan cast `as T` dan evict bila kadaluarsa.
- `now` opsional hanya untuk test (pola sama seperti `CachedEntitlements.isFresh`).
- **Murni Dart** — tidak import Flutter/Dio.

### 5.2 `QuranRepositoryBase` — base repository

Lokasi: `lib/features/quran/data/repositories/quran_repository_base.dart`.

```dart
abstract class QuranRepositoryBase implements QuranRepository {
  final QuranRemoteDataSource remoteDataSource;
  final QuranCacheManager cache;

  const QuranRepositoryBase(this.remoteDataSource, this.cache);

  Future<T> cached<T>(String key, Future<T> Function() fetch) async {
    final hit = cache.get<T>(key);
    if (hit != null) return hit;
    final value = await fetch();
    cache.put(key, value);
    return value;
  }
}
```

`QuranRepositoryImpl` berubah dari `implements QuranRepository` menjadi
`extends QuranRepositoryBase`, dengan constructor
`const QuranRepositoryImpl(super.remoteDataSource, super.cache)`. Setiap method
read-only membungkus fetch remote lewat `cached(key, () => ...)`.

Untuk `PageView` mushaf yang perlu merender halaman tetangga secara sinkron,
`QuranRepository` juga mengekspos `peekMushafPage(page)` — pembacaan cache
tanpa jaringan. `MushafPageCubit.getCachedPage()` memakainya lewat
`GetCachedMushafPageUseCase`, jadi tetap satu cache (repository), bukan cache
kedua di BLoC.

---

## 6. Kasus Khusus — `getChapters()` Offline Fallback

`getChapters()` sekarang punya fallback ke `quranSurahs` lokal saat remote
kosong/gagal. Cache **tidak boleh** menyimpan hasil fallback, karena akan
"membekukan" fallback selama 1 jam walau jaringan sudah pulih. Polanya:

```dart
Future<List<Surah>> getChapters() {
  final key = 'quran:chapters';
  final hit = cache.get<List<Surah>>(key);
  if (hit != null) return Future.value(hit);

  // Hanya hasil remote sukses yang di-cache; fallback lokal dilewati.
  return remoteDataSource.getChapters().then((chapters) {
    if (chapters.isEmpty) return _fallbackLocalSurahs();
    cache.put(key, chapters);
    return chapters;
  }).catchError((_) => _fallbackLocalSurahs());
}
```

(Error handling & validasi yang ada **dipertahankan**, tidak dihapus.)

---

## 7. Out of Scope (tidak dibuat)

- **Ayah audio URL** (`getAyahAudioUrl`): payload 1 string, jarang diulang,
  ditambah URL bisa berbeda per qari yang sedang diputar. Rekomendasi **skip** —
  tetap hit API. (Kalau mau, tinggal bungkus `cached(...)` satu baris.)
- **In-flight deduplication** (2 request bersamaan untuk key sama → keduanya
  fetch). MVP dibiarkan; reader mushaf yang preload halaman berdekatan adalah
  satu-satunya titik rawan dan dampaknya cuma 1-2 request ekstra.
- **Persistent storage** (SharedPreferences/DB): di luar permintaan.
- **Invalidasi otomatis saat user ganti reciter**: tidak perlu, key sudah
  membawa `recitationId`, jadi ganti qari = key berbeda = fetch baru.

---

## 8. Daftar File (dibuat/diubah saat eksekusi)

**Dibuat:**
1. `lib/core/services/quran_cache_manager.dart` — service cache.
2. `lib/features/quran/data/repositories/quran_repository_base.dart` — base repo.
3. `test/core/services/quran_cache_manager_test.dart` — unit test TTL (hit, miss,
   evict >1 jam, clear, key berbeda tidak tertukar).

**Diubah:**
4. `lib/features/quran/data/repositories/quran_repository_impl.dart` — extends
   base, bungkus fetch dengan `cached(...)` + key.
5. `docs/roadmap.md` — tambah Phase 9 (checklist).

**Tidak diubah:** domain layer, usecases, datasource, BLoC, route, UI. Caching
murni di lapisan data sehingga tidak ada perubahan kontrak domain.

> **Catatan registrasi DI.** Semua service internal (`core/services/*`) memakai
> `@lazySingleton` + `build_runner`. `QuranCacheManager` mengikuti pola itu.
> `RegisterModule` khusus objek eksternal/third-party (Dio, storage, Firebase),
> jadi service ini **tidak** ditaruh di `register_module.dart`. Kalau memang wajib
> di `RegisterModule`, bisa ditambah `@lazySingleton QuranCacheManager get quranCacheManager => QuranCacheManager();` — konfirmasi (§9).

---

## 9. Keputusan yang Perlu Konfirmasi

1. **TTL "1 jam idle"** → saya asumsikan per-entry 1 jam sejak ditulis. Benar,
   atau harus "clear semua setelah 1 jam app background"?
2. **Lokasi registrasi** → `@lazySingleton` (konsisten) vs literal di
   `register_module.dart` (sesuai kalimat permintaan).
3. **Ayah audio URL** → skip (rekomendasi) atau ikut di-cache.

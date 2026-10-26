# Bagaimana Mobile Mengetahui Status PRO/FREE

**Status:** Rujukan teknis untuk lapisan entitlement di aplikasi Flutter.
**Ruang lingkup:** Cara mobile mengetahui, menyimpan, dan menyegarkan status Pro/Free.
**Di luar ruang lingkup:** Pembelian/paywall (`POST /subscriptions/verify`, `in_app_purchase`) — dibahas terpisah. Kebijakan tier produk ada di `docs/qurafy-subscription-strategy.md`.

---

## 1. Jawaban singkat

> **Mobile mengetahui Pro/Free dengan bertanya ke server, lalu menyimpan jawabannya sebagai salinan sementara yang punya masa berlaku.**

Tiga hal yang harus dipahami berurutan:

1. **Satu sumber kebenaran:** `GET /api/v1/me/entitlements`.
2. **Satu salinan untuk tampilan:** snapshot di `SharedPreferences`, berlabel waktu.
3. **Satu batas waktu:** snapshot tidak boleh dipakai selamanya.

Klien **tidak pernah** menyimpulkan status sendiri (dari tanggal lokal, dari `features` yang dihitung ulang, atau dari token). Klien hanya menyimpan apa yang server katakan, beserta kapan server mengatakannya.

---

## 2. Apa yang sebenarnya ditanyakan mobile

Server mengembalikan satu objek `Entitlement` (§9.1.1 api-contract):

```json
{
  "tier": "pro",
  "status": "active",
  "expiresAt": "2027-03-01T00:00:00Z",
  "cancelAtPeriodEnd": false,
  "features": ["analytics_yearly", "archive_export", "unlimited_pause"],
  "limits": { "maxDaysPerPause": 0, "maxPausesPerPlan": 0, "...": "..." }
}
```

Pertanyaan "apakah saya Pro?" dijawab dari tiga field, dengan urutan tegas:

```
1. tier == "pro"?
2. status ∈ {active, grace}?
3. expiresAt == null ATAU expiresAt > sekarang?
```

Ketiganya harus terpenuhi. Logika ini **sudah ada** di `Entitlement.hasFeature()` dan `isPro`, tetapi perlu diperiksa: apakah `isPro` sudah memperhitungkan `expiresAt`? Saat ini (`lib/features/subscription/domain/entities/entitlement.dart`), `isPro` hanya melihat `tier`. Artinya snapshot lama dengan `tier: pro` yang `expiresAt`-nya sudah lewat **tetap dianggap Pro**. Ini celah nyata yang harus ditutup (lihat §6).

---

## 3. Kebijakan yang perlu diputuskan

Ini inti dari "bagaimana mobile tahu". Empat keputusan yang menentukan semuanya:

### 3.1 Kapan bertanya ke server

| Momen | Aksi | Alasan |
| --- | --- | --- |
| Login / cold start — cache **segar** | *(tidak ada request)* | cache adalah jawaban final sampai kedaluwarsa |
| Login / cold start — cache **basi / kosong** | `GET /me/entitlements` | belum ada salinan yang bisa dipercaya |
| App kembali ke depan — cache **segar** | *(tidak ada request)* | pindah aplikasi tidak boleh jadi request |
| App kembali ke depan — cache **basi**, sudah > 15 menit | `GET /me/entitlements` | menangkap refund/expired selama background |
| App kembali ke depan — cache basi, < 15 menit | *(tidak ada request)* | mencegah badai request saat offline |
| Aksi Pro ditolak `422` | `GET /me/entitlements` | klien salah mengira Pro; sinkronkan |
| Tombol coba-lagi di layar langganan | `GET /me/entitlements` | permintaan eksplisit pengguna |

Jeda 15 menit mengukur "kapan terakhir **mencoba**", bukan "kapan terakhir berhasil". Perangkat offline yang gagal berulang kali tetap tenang.

### 3.2 Berapa lama salinan boleh dipercaya

| Keadaan | TTL | Alasan |
| --- | --- | --- |
| Pro, `expiresAt` < 7 hari lagi | sampai `expiresAt` | batas alami masa aktif |
| Pro, `expiresAt` lebih dari 7 hari | **7 hari sejak ditulis** | refund/revoke tidak mengubah `expiresAt` |
| Pro, tanpa `expiresAt` (lifetime) | 7 hari | cabut/refund tetap harus terlihat |
| Free | 1 hari | upgrade pengguna tidak tertahan lama |

**Batas 7 hari itu penting.** Masa aktif setahun bukan alasan menahan cache setahun: refund dan pencabutan oleh operator **tidak mengubah** `expiresAt`, jadi tanpa batas atas ini keduanya tidak akan pernah terlihat di perangkat.

### 3.3 Apa yang ditampilkan saat server tidak bisa dihubungi

| Kondisi | Tampilan | Alasan |
| --- | --- | --- |
| Ada salinan, masih dalam TTL | pakai salinan | tidak perlu request sama sekali |
| Ada salinan, sudah lewat TTL | pakai salinan **dengan** penyaringan `expiresAt` | jangan bagikan Pro abadi |
| Tidak ada salinan | Free | aman secara default (fail-closed) |

### 3.4 Apakah cache boleh dipakai untuk menampilkan Pro

Ya, tetapi dengan dua syarat keras:

1. Selalu disaring `expiresAt` terhadap jam perangkat.
2. Apa pun yang ditampilkan, **server tetap menolak** aksi Pro dari akun Free (`422 *_PRO_REQUIRED`).

Poin 2 sudah ada di aplikasi dan itu yang membuat cache aman. Cache hanya memengaruhi tampilan, bukan hak.

---

## 4. Arsitektur yang disarankan

```
┌─────────────────────────────────────────────────────────────┐
│ Server                                                      │
│  GET /me/entitlements  ← satu-satunya penentu               │
│  Enforcement 422 *_PRO_REQUIRED di setiap aksi Pro          │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│ SubscriptionRepository  (kebijakan cache ada di sini)       │
│  • getEntitlements()                                        │
│      - baca salinan, saring expiresAt                       │
│      - request server                                       │
│      - sukses → tulis salinan                               │
│      - gagal  → kembalikan salinan bila layak               │
│  • clearCached(userId)                                      │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│ EntitlementCubit  (urutan state untuk UI)                   │
│  cache → loading → server/stale                             │
│  TIDAK menyimpan userId sebagai field                       │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│ UI  BlocBuilder / QfProFeatureWrapper / hasFeature()        │
└─────────────────────────────────────────────────────────────┘
```

**Kenapa cache diputuskan di Repository, bukan di domain:** cache adalah detail penyimpanan. `domain/` harus tetap pure Dart dan tidak tahu-menahu soal `SharedPreferences`. Repository sudah punya kedua data source, jadi ia tempat natural untuk kebijakan "coba lokal, lalu remote".

---

## 5. Bentuk state

Cubit perlu membedakan **dari mana** nilai yang sedang tampil berasal, karena UI kadang butuh kepastian server (mis. "upgrade berhasil, ini status barumu") sedangkan untuk gating semuanya setara.

```dart
EntitlementInitial    // belum ada apa pun
EntitlementLoading    // belum ada data, sedang memuat
EntitlementFromCache  // dari salinan lokal
EntitlementLoaded     // dikonfirmasi server
EntitlementStale      // server gagal, salinan lama masih dipakai
EntitlementError      // tidak ada data sama sekali → Free
```

Aturan turunan:

```dart
Entitlement? get entitlementOrNull => switch (this) {
  EntitlementLoaded(:final e)   => e,
  EntitlementFromCache(:final e) => e,
  EntitlementStale(:final e)     => e,
  _ => null,                     // Initial/Loading/Error
};

bool get isPro => entitlementOrNull?.isPro ?? false;
bool hasFeature(String key) => entitlementOrNull?.hasFeature(key) ?? false;
```

**`EntitlementError` tidak membawa `fallback`.** Dua makna berbeda ("offline tapi masih ada data" vs "tidak ada data") tidak boleh dicampur dalam satu tipe — konsumen jadi harus menebak dari isi field.

**Tidak ada flag `isStale` di dalam state cache.** Kalau UI tidak membedakan "cache segar" dan "cache basi", flag itu tidak dipakai siapa pun. Kalau nanti dibutuhkan, tambahkan saat ada konsumen nyata.

---

## 6. Celah yang harus ditutup lebih dulu

Sebelum bicara cache, ada dua masalah di kode yang berjalan sekarang:

### 6.1 `isPro` mengabaikan `expiresAt`

```dart
// lib/features/subscription/domain/entities/entitlement.dart
bool get isPro => tier == SubscriptionTier.pro;
```

Bila server suatu saat mengirim `tier: pro` dengan `expiresAt` yang sudah lewat (mis. response basi dari cache HTTP), aplikasi akan menganggap Pro.

**Perbaikan yang disarankan:**

```dart
bool get isPro {
  if (tier != SubscriptionTier.pro) return false;
  if (status != SubscriptionStatus.active &&
      status != SubscriptionStatus.grace) return false;
  final exp = expiresAt;
  return exp == null || exp.isAfter(DateTime.now().toUtc());
}
```

Ini menjadikan aturan §2 hidup di **domain**, sehingga berlaku untuk semua jalur — bukan hanya jalur cache.

### 6.2 `EntitlementCubit.refresh()` menelan kegagalan

```dart
Future<void> refresh() async {
  if (s is EntitlementLoaded) { emit(EntitlementLoading()); }   // isi hilang dulu
  ...
  result.fold(
    (failure) => emit(EntitlementError(failure.message)),
    ...
  );
}
```

Dua efek:

- **Kedipan:** saat offline, pengguna Pro melihat Loading → Free, padahal datanya masih ada.
- **Regresi:** nilai yang sudah diketahui dibuang dan diganti Free hanya karena satu request gagal.

Perbaikannya adalah menyimpan nilai terakhir dan mempertahankannya saat gagal (`EntitlementStale`).

### 6.3 `refresh()` tidak terikat identitas pengguna

Saat ini `refresh()` memanggil `GET /me/entitlements` yang identitasnya berasal dari token Bearer di header — jadi secara tidak langsung sudah benar. Tetapi begitu ada cache per pengguna, cubit **wajib** tahu `userId` untuk memilih slot cache. Jangan menyimpannya sebagai field cubit (hilang saat cubit dibuat ulang); baca dari sesi tersimpan setiap kali dibutuhkan.

---

## 7. Yang perlu dibuat

Minimal, tanpa melewati batas "cukup":

| # | Artefak | Isi |
| --- | --- | --- |
| 1 | `EntitlementLocalDataSource` | `get(userId)`, `save(userId, json)`, `clear(userId)`, `userIds()`. Simpan JSON mentah hasil response + `cachedAt`. |
| 2 | `SubscriptionRepository` (+impl) | `getEntitlements()` dengan kebijakan §3; `clearCached(userId)` |
| 3 | `EntitlementCubit` | state §5, urutan cache → server, `start()` / `refresh()` / `clear()` |
| 4 | `LogoutUseCase` | hapus cache **sebelum** `AuthRepository.logout()` |
| 5 | `Entitlement.hasFeature`/`isPro` | masukkan `expiresAt` & `status` (§6.1) |

**Yang sengaja tidak dibuat:**

- ❌ Model domain untuk cache — pakai `EntitlementsModel.fromJson` yang sudah ada, simpan JSON mentah.
- ❌ Use case per operasi cache — masuk ke method repository.
- ❌ Kelas `Params` baru untuk operasi cache.
- ❌ Tabel SQLite / Hive / dependensi baru — `SharedPreferences` sudah ada dan cukup.

---

## 8. Detail implementasi yang menentukan benar/tidaknya

### 8.1 Kunci cache per pengguna

```
entitlements_cache_<userId>
```

**Bukan** satu slot global. Alasannya: satu perangkat bisa dipakai berganti akun. Slot global berarti akun baru bisa membaca tier akun lama — kesalahan yang paling mahal untuk kasus ini.

Saat login, buang cache milik `userId` lain. Saat logout, buang milik pengguna aktif.

### 8.2 Urutan logout (jebakan halus)

`AuthRepository.logout()` memanggil `clearAuthData()` yang menghapus profil tersimpan. Bila pembersihan cache dipasang **setelah** itu, `userId` sudah tidak diketahui dan cache menjadi yatim.

**Tempat yang benar:** di dalam `LogoutUseCase`, sebelum `_repository.logout()`:

```dart
final user = await _repository.getCurrentUser();
if (user != null) await _clearCachedEntitlements(user.id);
return _repository.logout();
```

### 8.3 Timestamp disimpan dalam UTC

`cachedAt` dan `expiresAt` dibandingkan dalam UTC, agar perbedaan zona waktu perangkat tidak membuat cache "segar" atau "basi" secara keliru.

### 8.4 Cache rusak harus diabaikan

`jsonDecode` bisa gagal (format lama, file korup). Bungkus dengan `try/catch` dan kembalikan `null` — jangan sampai cache yang rusak membuat aplikasi tidak bisa memuat status dari server.

### 8.5 Jangan menyimpan apa pun yang sensitif

Isi cache hanya `tier`, `status`, `expiresAt`, `features`, `limits`. **Tidak ada token, email, atau data pribadi.** Karena itu `SharedPreferences` cukup dan `flutter_secure_storage` tidak diperlukan.

---

## 9. Skenario yang harus lolos

Ini definisi "mobile tahu Pro/Free dengan benar":

| # | Skenario | Hasil yang benar |
| --- | --- | --- |
| 1 | Pro membuka app offline, `expiresAt` belum lewat | tetap Pro |
| 2 | Pro membuka app offline, `expiresAt` sudah lewat | Free |
| 3 | Free yang baru upgrade, buka app | Pro setelah server menjawab |
| 4 | Pro yang di-refund saat app tertutup, lalu dibuka | Free setelah server menjawab |
| 5 | Offline tanpa cache sama sekali | Free (fail-closed) |
| 6 | Offline dengan cache | nilai terakhir dipertahankan, **bukan** turun ke Free |
| 7 | Ganti akun di perangkat yang sama | tidak mewarisi tier akun sebelumnya |
| 8 | Logout lalu login lagi | tidak ada cache yatim |
| 9 | Cache rusak | diabaikan, app tetap memuat dari server |
| 10 | Cubit dibuat ulang (hot restart) | tetap benar, tidak menampilkan Free |
| 11 | Free memanggil aksi Pro | ditolak server `422`, bukan hanya UI |
| 12 | Jam perangkat dimajukan | Pro tetap dibatasi `expiresAt` server |

---

## 10. Anti-pola

| Anti-pola | Kenapa salah |
| --- | --- |
| Menyimpan status Pro di JWT lalu mempercayainya | JWT bisa basi sampai 15 menit |
| Menghitung status dari `features` di klien | `features` adalah turunan, `tier`+`status`+`expiresAt` adalah sumber |
| Cache tanpa TTL | refund/revoke tidak akan pernah terlihat |
| Cache tanpa penyaringan `expiresAt` | Pro abadi di perangkat yang lama offline |
| Satu slot cache global | akun baru mewarisi Pro akun lama |
| Menyimpan `userId` sebagai field cubit | hilang saat cubit dibuat ulang → diam-diam Free |
| Membuang nilai lama saat request gagal | regresi Pro → Free hanya karena offline |
| Mengandalkan UI sebagai penjaga Pro | mudah dilewati; server wajib menolak juga |
| Menambah SQLite/Hive untuk 6 field | dependensi & kompleksitas tanpa manfaat |

---

## 11. Kondisi repo saat ini

Sudah diimplementasikan:

| Komponen | Status |
| --- | --- |
| `GET /me/entitlements` + `EntitlementsModel` | ✅ |
| `EntitlementCubit` global di root | ✅ |
| Gating UI (`hasFeature`, `QfProFeatureWrapper`) | ✅ |
| Penanganan `422 *_PRO_REQUIRED` per fitur | ✅ |
| `isPro`/`isEntitledAt` memeriksa `expiresAt` + `status` | ✅ |
| Nilai lama dipertahankan saat request gagal (`EntitlementStale`) | ✅ |
| Cache lokal per `userId` di `SharedPreferences` | ✅ |
| TTL mengikuti `expiresAt` dengan batas 7 hari | ✅ |
| Cache-first: cache segar = tanpa request | ✅ |
| Throttle `resumed` 15 menit (dihitung dari percobaan) | ✅ |
| Pembersihan cache saat logout | ✅ |
| Pembelian (`POST /subscriptions/verify`) | ❌ di luar scope |

### API cubit

| Method | Kapan dipanggil | Menembak server? |
| --- | --- | --- |
| `start()` | splash & login | hanya bila cache kosong/basi |
| `refreshIfStale()` | app `resumed` | hanya bila basi **dan** > 15 menit |
| `refreshNow()` | setelah `422`, tombol coba-lagi | selalu |
| `clear()` | logout | tidak |

### Jebakan yang pernah menggigit

**Logout melewatkan pembersihan state.** `AuthBloc` berjalan
`Authenticated → AuthLoading → Unauthenticated`. Filter listener yang berbunyi
`prev is Authenticated && curr is Unauthenticated` tidak pernah cocok, karena
saat `curr` menjadi `Unauthenticated`, `prev` sudah `AuthLoading`. Akibatnya
state Pro milik akun lama tetap terpakai, dan aksi Pro dari akun Free baru
dikirim ke server lalu ditolak `422`.

Perbaikannya: putuskan dari `curr` saja
(`shouldReactToAuthChange` di `entitlement_listener.dart`), dan pastikan
pembersihan cache juga terjadi di `LogoutUseCase` — bukan bergantung pada urutan
listener widget.

---

## 12. Ringkas

- Mobile tahu Pro/Free **hanya** dari `GET /me/entitlements`.
- Salinan lokal boleh dipakai untuk tampilan, **selalu** disaring `expiresAt`.
- Cache segar = **tidak ada request**; server hanya dipanggil saat cache basi, setelah 15 menit, atau saat klien terbukti salah (`422`).
- TTL dibatasi 7 hari agar refund/revoke tetap terlihat walau `expiresAt` masih jauh.
- Saat offline: pertahankan nilai terakhir, jangan turun ke Free.
- Server tetap penentu akhir lewat `422 *_PRO_REQUIRED`.

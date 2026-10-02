# Mobile Implementation Guide: Arsip Khatam

**Rujukan wire contract:** `docs/api-contract.md` §3.15–§3.18. **Policy Free/Pro:** `docs/qurafy-subscription-strategy.md` §2. **Target backend:** `docs/backend-subscription-next-features-spec.md` §5.4. Arsip dasar Free; export/share Pro. Entitlement enforcement untuk export belum diverifikasi/diimplementasikan.

Dokumen ini memandu implementasi Arsip Khatam di aplikasi Qurafy (Flutter), dari entry point dan daftar sampai detail, ekspor CSV, dan berbagi ringkasan.

**Prasyarat backend:** migration `0021_khatam_archive_adjustment_count.sql` sudah diterapkan, endpoint arsip sudah tersedia, dan aplikasi memakai access token yang masih valid.

---

## 1. Tujuan dan Batas Fitur

Arsip menyimpan jejak tiap perjalanan khatam yang benar-benar selesai. Ini adalah riwayat yang bisa dibuka kembali, bukan dashboard analytics baru dan bukan rencana aktif.

| Kemampuan | Gratis | Pro |
| --- | --- | --- |
| Melihat daftar semua khatam selesai | Ya, tanpa batas jumlah/usia | Ya |
| Membuka ringkasan dasar per khatam | Ya | Ya |
| Mengekspor seluruh riwayat sebagai CSV | Tidak | Ya |
| Mendapat payload ringkasan untuk dibagikan | Tidak | Ya, native share sheet dari mobile |

Jangan mengunci daftar atau detail arsip berdasarkan status langganan. Export CSV dan share summary Pro-gated sesuai `docs/qurafy-subscription-strategy.md`; gunakan `422 ARCHIVE_EXPORT_PRO_REQUIRED` untuk export dan `422 ARCHIVE_SHARE_PRO_REQUIRED` untuk share. Backend perlu memverifikasi entitlement server-side. Bila Pro berakhir, pertahankan akses melihat arsip dan seluruh data; batasi hanya operasi export/share yang memerlukan Pro.

Arsip hanya menampilkan plan `completed`. Jangan menampilkan plan `active` atau `cancelled` sebagai khatam, dan jangan menambah tombol untuk menghapus arsip.

---

## 2. Alur Pengguna dan Navigasi

Entry point yang disarankan adalah dari halaman Khatam/riwayat, tanpa mengubah dashboard aktif:

```text
[Halaman Khatam / Riwayat]
       │
       ├── Muat GET /plans?status=completed&page=1&limit=10
       │
       ├── Ketuk arsip ──▶ [Detail ringkasan]
       │                     ├── Ekspor riwayat (Pro)
       │                     └── Bagikan (Pro) ──▶ payload API ──▶ native share sheet
       │
       └── Scroll ke bawah ──▶ muat halaman berikutnya jika hasNextPage
```

Perilaku layar:

- **Loading awal:** tampilkan skeleton/list loading, bukan data contoh.
- **Daftar kosong:** jelaskan bahwa arsip akan muncul setelah khatam selesai. Jangan membuat placeholder yang terlihat seperti khatam.
- **Error jaringan:** tampilkan pesan dan aksi coba lagi; pertahankan data yang sudah ada bila sedang memuat halaman selanjutnya.
- **Pagination:** pakai `pagination.hasNextPage`; hindari menghitung ulang total halaman di client.
- **Detail tidak ditemukan:** `404 KHATAM_ARCHIVE_NOT_FOUND` berarti arsip tidak tersedia bagi akun ini. Kembali ke daftar dan refresh; jangan membedakan ID milik akun lain.
- **Ekspor (Pro):** mulai dari menu daftar atau detail. Ekspor selalu mencakup seluruh arsip, bukan hanya item/halaman yang sedang terlihat. Jika bukan Pro, tampilkan paywall/penjelasan tanpa memanggil endpoint export.
- **Share (Pro):** hanya tampilkan aksi Pro jika status tier sudah diketahui Pro. Jika status tier belum ada/unknown, sembunyikan atau tampilkan paywall sesuai pola Pro aplikasi; server tetap menjadi otoritas terakhir.
- **Downgrade:** daftar, detail, dan histori tetap dapat dibuka; hanya export/share yang terkunci. Jangan menghapus file hasil export atau data archive yang sudah tersimpan di server.

---

## 3. Model Data Dart

Ikuti lokasi feature-first dan pola model/repository/use case yang dipakai repository Flutter. Berikut bentuk domain minimum; sesuaikan `Equatable`/Freezed dan serializer dengan konvensi repo mobile.

```dart
class KhatamStartingSurah {
  const KhatamStartingSurah({required this.number, required this.name});

  final int number;
  final String name;
}

class KhatamArchive {
  const KhatamArchive({
    required this.planId,
    required this.title,
    required this.startPosition,
    required this.startSource,
    required this.startDate,
    required this.completedAt,
    required this.totalDays,
    required this.totalReadingSeconds,
    required this.pagesRead,
    required this.startingSurah,
    required this.adjustmentCount,
  });

  final String planId;
  final String title;
  final ReadingPosition startPosition;
  final String startSource;
  final DateTime startDate; // parse YYYY-MM-DD sebagai tanggal lokal/date-only
  final DateTime completedAt; // RFC3339 instant dari server
  final int totalDays;
  final int totalReadingSeconds;
  final int pagesRead;
  final KhatamStartingSurah startingSurah;
  final int? adjustmentCount; // null = data legacy tidak diketahui; bukan nol
}

class KhatamArchivePage {
  const KhatamArchivePage({required this.items, required this.pagination});

  final List<KhatamArchive> items;
  final Pagination pagination;
}

class KhatamArchiveShareSummary {
  const KhatamArchiveShareSummary({
    required this.startDate,
    required this.completedAt,
    required this.totalDays,
    required this.totalReadingSeconds,
    required this.pagesRead,
    required this.startingSurah,
  });

  final DateTime startDate;
  final DateTime completedAt;
  final int totalDays;
  final int totalReadingSeconds;
  final int pagesRead;
  final KhatamStartingSurah startingSurah;
}
```

Parser perlu menerima `adjustmentCount: null`. Jangan mengubahnya menjadi `0`, karena `0` berarti tidak ada penyesuaian yang tercatat, sedangkan `null` berarti jumlah historis tidak diketahui.

`pagesRead` adalah jumlah halaman mushaf unik yang pernah disentuh sesi plan. Nilai ini mungkin lebih kecil dari 604 jika pengguna memulai dari posisi selain awal; jangan menghitung ulang dari `startPosition` dan jangan menjumlahkan halaman lokal.

Jangan masukkan reflection, tadabbur note, alasan jeda, session list, atau nama plan bebas ke `KhatamArchiveShareSummary`.

---

## 4. Endpoint dan Data Source

Semua endpoint memakai base client yang sama dengan Khatam Tracker:

- `Authorization: Bearer <accessToken>`
- `X-App-Key`
- `X-App-Secret`
- `X-Timezone` bila diwajibkan oleh client global

Jangan mengirim `requestId`; endpoint arsip bersifat read-only.

### 4.1 Daftar arsip

```http
GET /api/v1/tracker/khatam/plans?status=completed&page=1&limit=10
```

Respons sukses berbentuk paginated standard:

```json
{
  "code": "200",
  "message": "success",
  "data": [
    {
      "planId": "f8c3b2a1-1234-5678-90ab-cdef12345678",
      "title": "Khatam Ramadhan",
      "startPosition": {
        "page": 1,
        "surah": 1,
        "verse": 1,
        "juz": 1,
        "surahName": "Al-Fatihah"
      },
      "startSource": "manual",
      "startDate": "2026-09-06",
      "completedAt": "2026-10-06T12:30:00Z",
      "totalDays": 30,
      "totalReadingSeconds": 45000,
      "pagesRead": 604,
      "startingSurah": { "number": 1, "name": "Al-Fatihah" },
      "adjustmentCount": null
    }
  ],
  "pagination": {
    "page": 1,
    "limit": 10,
    "totalItems": 1,
    "totalPages": 1,
    "hasNextPage": false
  }
}
```

Catatan implementasi:

- Wajib kirim `status=completed`; nilai status lain atau kosong ditolak `400 INVALID_REQUEST`.
- Default `page=1`, `limit=10`; maksimum `limit=50`. Gunakan `page` dan `hasNextPage` dari respons.
- `data` adalah array langsung di root `data`, bukan `data.items`.
- Daftar kosong yang sah berbentuk `"data": []`.
- Urutan terbaru ditentukan server; jangan mengurutkan ulang secara lokal.

### 4.2 Detail arsip

```http
GET /api/v1/tracker/khatam/plans/{planId}/archive
```

Objek `data` memiliki shape yang sama dengan satu item list. Gunakan `planId` dari item arsip. Jangan memakai endpoint `GET /plans/{id}` sebagai pengganti ringkasan arsip; endpoint archive memastikan status completed dan mengembalikan metrik perjalanan.

### 4.3 Ekspor semua arsip sebagai CSV

```http
GET /api/v1/tracker/khatam/plans/archive/export
```

Sukses mengembalikan body CSV langsung, bukan envelope JSON:

- `Content-Type: text/csv; charset=utf-8`
- `Content-Disposition: attachment; filename="qurafy-khatam-archive.csv"`
- Endpoint export memerlukan Pro; Free menerima `422 ARCHIVE_EXPORT_PRO_REQUIRED`. Daftar dan detail arsip tetap gratis.
- Header/kolom urut: `planId,title,startPage,startSurah,startVerse,startJuz,startSource,startDate,completedAt,totalDays,totalReadingSeconds,pagesRead,startingSurahNumber,startingSurahName,adjustmentCount`
- `adjustmentCount` kosong untuk data lama yang tidak diketahui.

Alur Flutter:

1. Panggil endpoint memakai response type bytes/string sesuai HTTP client.
2. Simpan file sementara dengan nama `qurafy-khatam-archive.csv` memakai mekanisme file/share yang sudah digunakan aplikasi.
3. Tawarkan native share sheet atau file saver sesuai platform.
4. Hapus file sementara setelah lifecycle file selesai jika pola aplikasi mengharuskannya.
5. Tampilkan error bila request gagal; jangan membuat CSV sendiri dari page list karena export endpoint berisi seluruh riwayat dan bukan hanya halaman yang dimuat.

Jangan decode respons ekspor sebagai JSON. Backend sudah melakukan escaping CSV dan menetralkan teks yang berpotensi dianggap formula spreadsheet.

### 4.4 Payload ringkasan berbagi Pro

```http
GET /api/v1/tracker/khatam/plans/{planId}/archive/share
```

Respons `data` hanya:

```json
{
  "startDate": "2026-09-06",
  "completedAt": "2026-10-06T12:30:00Z",
  "totalDays": 30,
  "totalReadingSeconds": 45000,
  "pagesRead": 604,
  "startingSurah": { "number": 1, "name": "Al-Fatihah" }
}
```

Mobile bertanggung jawab menyusun tampilan kartu/teks sharing dari payload ini dan memanggil native share sheet. Server tidak mengembalikan gambar atau public URL.

- Jangan kirim nama plan, caption buatan user, reflection, catatan, alasan pause, atau field tambahan ke kartu.
- Jangan menyatakan payload berhasil dibagikan sebelum native share UI menerima payload.
- `422 ARCHIVE_SHARE_PRO_REQUIRED`: tampilkan alur upgrade Pro sesuai pola aplikasi. Jangan retry otomatis.
- Resolver Pro backend untuk export/share belum diverifikasi. Sampai server entitlement aktif, endpoint target dapat menolak request Pro; tampilkan state retry/support yang jelas dan jangan membuka akses hanya berdasarkan flag lokal atau UI tier.

---

## 5. Repository dan State Management

Ikuti struktur feature Khatam/Analytics yang sudah ada di aplikasi Flutter. Pisahkan setidaknya:

- **Remote data source:** request list, detail, CSV bytes, dan share summary.
- **Repository:** konversi DTO → entity, pemetaan failure, dan pagination.
- **Use case/notifier:** load first page, load next page, refresh, load detail, export, share.
- **Presentation:** archive list, archive detail, loading/empty/error, paging, export/share actions.

Gunakan state machine yang sudah dipakai pada project. State minimal daftar:

```text
initial → loading → loaded(items, pagination)
                    ├── loadingNextPage
                    └── refreshing
failure → error(previousItems?)
```

Aturan state:

- Cegah dua request next-page untuk nomor halaman yang sama secara bersamaan.
- Jangan append halaman kedua kali jika retry mengembalikan page yang sama; deduplicate berdasarkan `planId` bila repository memang memungkinkan retry bersamaan.
- Refresh memuat page pertama dan mengganti daftar, bukan append.
- Jika detail tidak ditemukan setelah data list stale, refresh daftar satu kali lalu tampilkan not-found state bila tetap tidak ada.
- Cache arsip boleh berada di memori sesuai pola aplikasi; jangan menulis summary share/CSV ke cache persisten bersama bila dapat diakses akun lain.

---

## 6. UI Ringkasan

### 6.1 Kartu item daftar

Tampilkan informasi ringkas, misalnya:

- nama/title plan;
- tanggal mulai → tanggal selesai;
- jumlah hari;
- halaman unik dibaca;
- nama surah awal.

`totalReadingSeconds` dapat ditampilkan sebagai durasi (mis. jam/menit) menggunakan formatter lokal aplikasi. `completedAt` adalah RFC3339 instant; ubah ke timezone perangkat untuk display tanggal/waktu jika menampilkan jam. `startDate` adalah date-only `YYYY-MM-DD`, jangan geser tanggalnya karena konversi timezone.

### 6.2 Detail

Tampilkan semua ringkasan dasar dari API:

- posisi awal (`page`, surah, ayat, juz) dan sumber posisi (`manual`/`scan`) bila dibutuhkan UI;
- tanggal mulai dan selesai;
- total hari;
- total waktu baca;
- halaman unik;
- surah awal;
- jumlah penyesuaian bila diketahui.

Aturan `adjustmentCount`:

- `null`: tampilkan label netral seperti “Riwayat penyesuaian tidak tersedia untuk khatam lama” atau sembunyikan metrik ini.
- `0`: bila aplikasi menampilkan metrik, tampilkan angka nol.
- `> 0`: tampilkan nilai tanpa menilai pengguna (bukan skor atau kegagalan).

### 6.3 Privasi

Arsip hanya ringkasan milik akun yang login. Tidak ada layar statistik atau kartu share yang menampilkan catatan tadabbur, refleksi, alasan pause, atau data pribadi lain. Jangan membangun perbandingan dengan pengguna lain atau ranking.

---

## 7. Error Handling

| HTTP | Code | Arti untuk mobile | Perilaku |
| --- | --- | --- | --- |
| `400` | `INVALID_REQUEST` | Query status/page/limit tidak valid | Periksa bug parameter; jangan tampilkan sebagai kesalahan pengguna bila param dibentuk aplikasi. |
| `401` | `UNAUTHORIZED` | Token/header auth tidak valid | Jalankan refresh/login flow global. |
| `404` | `KHATAM_ARCHIVE_NOT_FOUND` | Arsip tidak ada, bukan milik akun, belum completed, atau timestamp tidak valid | Pesan generik; kembali ke daftar/refresh, jangan membedakan kepemilikan. |
| `422` | `ARCHIVE_EXPORT_PRO_REQUIRED` | CSV export memerlukan Pro atau entitlement belum tersedia | Buka upgrade flow; daftar dan detail tetap dapat digunakan. |
| `422` | `ARCHIVE_SHARE_PRO_REQUIRED` | Share summary butuh Pro atau resolver belum tersedia | Buka upgrade flow atau tampilkan bahwa share belum tersedia. Daftar/detail tetap dapat digunakan. |
| `5xx` / network | Kegagalan server/jaringan | Data belum dapat dimuat/disimpan | Pertahankan data yang ada, sediakan retry; ekspor/share tidak dianggap berhasil. |

Jangan memetakan `null adjustmentCount` menjadi error dan jangan menganggap `pagesRead == 0` sebagai kegagalan parsing.

---

## 8. Endpoint Registry

Tambahkan ke `ApiEndpoints` dengan konvensi yang sudah ada:

```dart
static const String khatamArchives = '/api/v1/tracker/khatam/plans';
static const String khatamArchiveExport =
    '/api/v1/tracker/khatam/plans/archive/export';
static String khatamArchive(String planId) =>
    '/api/v1/tracker/khatam/plans/$planId/archive';
static String khatamArchiveShare(String planId) =>
    '/api/v1/tracker/khatam/plans/$planId/archive/share';
```

Untuk list, tambahkan `status=completed`, `page`, dan `limit` sebagai `queryParameters`. Endpoint export harus menggunakan response mode non-JSON yang didukung client (bytes/string); jangan menambah endpoint alternatif atau mengubah URL yang dikontrak.

---

## 9. Test Checklist

### Unit tests

- Parse response list/detail termasuk `adjustmentCount: null` dan `0`.
- `startDate` `YYYY-MM-DD` tidak bergeser sehari pada timezone perangkat.
- Pagination meneruskan page/limit, mematuhi `hasNextPage`, dan tidak menggandakan item setelah retry.
- Share DTO tidak memuat title, adjustment count, refleksi, catatan, atau alasan pause.
- Error mapper mengenali `KHATAM_ARCHIVE_NOT_FOUND`, `ARCHIVE_EXPORT_PRO_REQUIRED`, dan `ARCHIVE_SHARE_PRO_REQUIRED`.
- CSV response diperlakukan sebagai file, bukan JSON.

### Widget tests

- Loading, empty, loaded, error, retry, pagination spinner.
- Tapping item membuka detail berdasarkan `planId`.
- `adjustmentCount == null` tidak menampilkan `0` palsu.
- Aksi ekspor terkunci untuk Free/unknown; pada Pro memanggil export endpoint sebelum membuka native share/save flow.
- Aksi share terkunci untuk Free/unknown; pada Pro memanggil share endpoint sebelum native share sheet.

### Integration tests

- Login sebagai Pro → daftar arsip → buka detail → ekspor CSV berhasil.
- Login sebagai Free → daftar/detail dapat dibuka; export mengembalikan `ARCHIVE_EXPORT_PRO_REQUIRED`.
- Plan aktif/batal tidak pernah muncul di daftar.
- Share Pro menggunakan payload server dan hanya menampilkan ringkasan yang diizinkan.
- Akun Gratis tetap dapat membuka arsip setelah status Pro berakhir.
- Logout/account switch membersihkan state/cache arsip akun sebelumnya.

---

## 10. Kriteria Selesai Mobile

- [ ] Entry point riwayat khatam dan layar list/detail tersedia.
- [ ] Daftar paginated memakai endpoint completed dan menampilkan empty/loading/error dengan benar.
- [ ] Ringkasan dasar tampil tanpa menghitung ulang metrik dari analytics lokal.
- [ ] Arsip lama dengan `adjustmentCount: null` ditangani sebagai unknown.
- [ ] CSV seluruh arsip dapat diunduh/dibagikan tanpa parsing JSON.
- [ ] Share summary meminta endpoint Pro, lalu memakai native share sheet; tidak membuat public link atau memasukkan data privat.
- [ ] Error `404` dan `422` diperlakukan sesuai tabel §7.
- [ ] Tes model/repository/widget/integration yang relevan lulus.

# Spec: Reader Mushaf Teks (604 Halaman)

Status: **Draft untuk review** — belum diimplementasikan.
Terakhir diperbarui: 2026-11-01.

Dokumen ini menjelaskan rancangan reader **mushaf teks**: teks Arab mengalir
per halaman mushaf (1–604), tanpa kartu per ayat dan tanpa terjemahan, dengan
navigasi halaman ala mushaf.

Fokus dokumen ini: **apakah API yang ada sekarang cukup?** Jawabannya di §3.

---

## 1. Ringkasan

| Aspek | Keputusan |
|---|---|
| Jenis mushaf | **Teks** (bukan gambar 604 PNG) |
| Cakupan | **Reader penuh** dengan navigasi halaman, menggantikan reader per-ayat saat `readerMode == 'mushaf'` |
| Sumber data | **API yang ada** — `GET /quran/chapters/:chapter/verses` + `Verse.pageNumber` |
| Aset baru | **Tidak ada** |
| Perubahan BE | **Tidak diperlukan untuk MVP** (opsional di §7) |

`readerMode` **sudah ada** di `UserSettings`, sudah diserialisasi, sudah punya
toggle UI — tapi **belum dibaca** oleh reader. Implementasi ini mengaktifkannya.

---

## 2. Kondisi sekarang

| Komponen | Kondisi |
|---|---|
| `UserSettings.readerMode` | Ada (`'verse'` / `'mushaf'`), default `'verse'` |
| `ReaderModeSelector` | Ada di halaman preferensi; toggle Per Ayat / Per Halaman |
| `ReaderPreviewCard` | Sudah menggambar preview "page mode" |
| `QfReaderShell` | **Tidak membaca `readerMode`** — selalu render `QfVerseListView` |
| `Verse.pageNumber` | **Ada** (1–604), kontrak menunjukkan nilai 1, 22, 49 |
| Endpoint per halaman | **Tidak ada** (`/quran/pages/:page/verses` tidak eksis) |
| Aset mushaf | Tidak ada |

Penting: `page` pada `GET /chapters/:id/verses` adalah **paginasi API**
(20–50 ayat per respons), **bukan** nomor halaman mushaf. Jangan tertukar.

---

## 3. Apakah API yang ada cukup? — **Ya, untuk MVP**

### 3.1 Yang tersedia

`GET /api/v1/quran/chapters/:chapter/verses?page=N&per_page=50`

Setiap ayat membawa:
- `verseNumber`, `verseKey`
- **`pageNumber`** ← kunci pengelompokan halaman mushaf
- `textImlaei`, `textIndopak`, `textUthmani`
- `bismillahPre`

`GET /api/v1/quran/metadata` → `totalPages: 604`, `totalVerses: 6236`.

### 3.2 Strategi: kelompokkan berdasarkan `pageNumber`

```
chapters/1/verses  → semua ayat Al-Fatihah (pageNumber 1)
chapters/2/verses  → Al-Baqarah, pageNumber 1..49
```

Halaman mushaf dibentuk dengan **`groupBy(pageNumber)`** atas ayat yang dimuat.

**Kasus batas yang wajib ditangani:** satu halaman mushaf bisa memuat **dua surah**.
Contoh nyata: halaman 1 = `1:1..1:7`, halaman 2 = `2:1..2:5`. Artinya untuk
membentuk halaman 1 dan 2 utuh, mobile harus memuat **Al-Fatihah dan awal
Al-Baqarah sekaligus**.

### 3.3 Pola yang sudah ada di repo

`QuranRepositoryImpl.getChapterVerseRange()` sudah memakai pola yang persis
dibutuhkan: loop `page++` sampai `hasNextPage == false`, kumpulkan ayat, urutkan.
Pola ini bisa diadaptasi menjadi `getMushafPage(pageNumber)`.

### 3.4 Batas jujur dari pendekatan ini

| Batasan | Dampak | Mitigasi |
|---|---|---|
| Tidak ada data line-break 15 baris | Halaman tidak presisi seperti mushaf Madinah; teks mengalir bebas | Terima sebagai "mushaf teks mengalir" |
| Tidak ada data posisi kata per baris | Tidak bisa render persis cetakan | Sama seperti di atas |
| Halaman lintas surah perlu fetch 2 surah | Tambahan request di batas surah | Cache per halaman (§5.3) |
| Tidak bisa lompat langsung ke halaman 300 | Harus tahu halaman 300 milik surah apa | Butuh indeks halaman→surah (§5.2) |

**Kesimpulan:** API cukup untuk mushaf **teks mengalir**. Tidak cukup untuk
mereplikasi layout 15 baris cetakan Madinah secara presisi — itu butuh data
line-break dari sumber lain (§7).

---

## 4. Rancangan UI

### 4.1 Anatomi halaman

```
┌─────────────────────────────────────┐
│  ‹  Al-Baqarah            ⋯   ›     │  ← header (surah aktif, navigasi)
├─────────────────────────────────────┤
│                                     │
│         بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ    │  ← bismillah (hanya di awal surah)
│         ٱلرَّحِيمِ                    │
│                                     │
│  ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ ۝٢   │  ← teks mengalir, RTL
│                                     │
│  ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ ۝٣            │
│  مَـٰلِكِ يَوْمِ ٱلدِّينِ ۝٤            │
│                                     │
│                                     │
│                  ٢                  │  ← nomor halaman mushaf (footer)
└─────────────────────────────────────┘
```

### 4.2 Aturan tampilan

| Elemen | Aturan |
|---|---|
| Teks Arab | Satu blok `Text.rich` mengalir, `textAlign: justify`, `textDirection: rtl` |
| Nomor ayat | `۝` (U+06DD) diikuti angka Arab — bagian dari teks, bukan widget |
| Terjemahan | **Tidak ditampilkan** (mushaf murni) |
| Transliterasi | **Tidak ditampilkan** |
| Font | Mengikuti `arabicFontFamily` pengguna |
| Ukuran font | Mengikuti `arabicFontSize`, dengan batas minimum agar terbaca |
| Tinggi baris | Lebih besar dari mode ayat (≈2.4–2.6) untuk kesan mushaf |
| Highlight audio | Ayat aktif diberi warna latar lembut |

### 4.3 Navigasi

| Aksi | Perilaku |
|---|---|
| Swipe kiri/kanan | Halaman berikutnya/sebelumnya (`PageView` horizontal) |
| Tombol `⋮` | Lompat ke surah / juz / halaman |
| Tap ayat | Toggle highlight / mulai audio dari ayat itu |
| Long-press ayat | Aksi ayat (bookmark, favorit, salin) |

---

## 5. Arsitektur

### 5.1 Lapisan

```
MushafPageView (PageView horizontal, 1..604)
  └── MushafPageBloc            state: MushafPageLoaded(page, verses, surahRange)
        └── GetMushafPageUseCase
              └── QuranRepository.getMushafPage(pageNumber)
                    └── QuranRemoteDataSource.getChapterVerses(...)   [yang ada]
```

### 5.2 Indeks halaman → surah (wajib)

Karena tidak ada endpoint per halaman, mobile perlu tahu **halaman X milik surah apa**.
Dua opsi:

**Opsi A — indeks statis di aset (rekomendasi MVP).**
Bundel JSON kecil: `[{page:1, chapter:1, startVerse:1}, ...]` untuk 604 halaman.
Ukuran < 20 KB. Dibuat sekali dari data `pageNumber` saat build. Ini cara paling
murah dan offline-friendly.

**Opsi B — bangun runtime saat pertama dibuka.**
Muat seluruh metadata + beberapa surah, lalu cache. Lebih mahal, tapi tanpa aset.

**Opsi C — minta BE sediakan `GET /quran/pages` (§7).**
Paling bersih jangka panjang.

### 5.3 Cache per halaman

Halaman yang sudah dimuat disimpan di memori (LRU, mis. 10 halaman) agar swipe
maju-mundur tidak memicu request berulang. Halaman lintas surah: simpan hasil
gabungan, bukan per surah.

### 5.4 Titik integrasi di kode

| File | Perubahan |
|---|---|
| `lib/core/widgets/reader/qf_reader_shell.dart` | Baca `settings.readerMode`; jika `'mushaf'` render `QfMushafView`, selain itu `QfVerseListView` (jalur sekarang, tidak diubah) |
| **baru** `lib/features/quran/presentation/mushaf/qf_mushaf_view.dart` | `PageView` + navigasi + header halaman |
| **baru** `lib/features/quran/presentation/mushaf/mushaf_page_bloc.dart` | Load halaman, cache, error/retry |
| **baru** `lib/features/quran/domain/usecases/get_mushaf_page_use_case.dart` | Ambil ayat untuk satu halaman |
| `lib/features/quran/data/repositories/quran_repository_impl.dart` | Tambah `getMushafPage(int pageNumber)` mengikuti pola `getChapterVerseRange` |
| **baru** `assets/quran/page_index.json` | Indeks halaman → surah (§5.2 Opsi A) |

**Prinsip:** jalur `readerMode == 'verse'` **tidak disentuh**. Risiko regresi
pada reader yang sudah jalan diminimalkan.

---

## 6. Rencana implementasi bertahap

| Tahap | Isi | Hasil yang bisa dilihat |
|---|---|---|
| **1. Fondasi data** | `getMushafPage()`, indeks halaman, unit test | Bisa minta "halaman 5" dan dapat ayat yang benar |
| **2. Halaman tunggal** | `QfMushafView` satu halaman, tanpa swipe | Halaman mushaf tampil benar |
| **3. Navigasi** | `PageView` + swipe + lompat surah | Terasa seperti mushaf |
| **4. Integrasi** | `readerMode` di `QfReaderShell` + toggle | Pengguna bisa pindah mode |
| **5. Audio & aksi** | Highlight ayat aktif, bookmark, favorit | Setara reader per-ayat |
| **6. Poles** | Animasi transisi, nomor halaman, tema | Siap rilis |

Tiap tahap punya test sendiri; jangan lanjut sebelum tahap sebelumnya hijau.

---

## 7. Opsional: perbaikan di BE (tidak memblokir MVP)

Kalau nanti mau lebih presisi dan lebih ringan:

| Usulan endpoint | Manfaat |
|---|---|
| `GET /quran/pages` | Daftar 604 halaman: nomor, surah awal/akhir, ayat awal/akhir. Menghapus kebutuhan aset indeks (§5.2). |
| `GET /quran/pages/:page/verses` | Satu request per halaman — tidak perlu menggabung 2 surah. |
| `line_starts` / `line_count` per halaman | Memungkinkan layout **15 baris presisi** seperti cetakan Madinah. Ini satu-satunya cara mencapai mushaf visual autentik. |

Tanpa ketiganya, mushaf teks **tetap bisa jalan** — hanya tidak presisi 15 baris.

---

## 8. Test yang direncanakan

**Unit**
- `getMushafPage(1)` → ayat `1:1..1:7` (pageNumber 1)
- `getMushafPage(2)` → ayat `2:1..2:5` (halaman lintas surah)
- `getMushafPage(604)` → halaman terakhir, tidak overflow
- Halaman tidak valid (0, 605) → error terdefinisi
- Indeks halaman → surah konsisten untuk 604 entri

**Widget**
- Teks Arab memakai `textForFont(fontFamily)` yang benar
- Terjemahan & transliterasi tidak tampil di mode mushaf
- Nomor halaman tampil
- Swipe mengubah halaman
- Mode `verse` tidak berubah perilakunya (regresi)

---

## 9. Risiko

| Risiko | Tingkat | Mitigasi |
|---|---|---|
| Halaman lintas surah salah gabung | Sedang | Test khusus halaman 1–2, 49–50, 603–604 |
| `pageNumber` API tidak cocok mushaf standar | **Tinggi** | Verifikasi sampel sebelum tahap 2 (lihat §10) |
| Regresi reader per-ayat | Sedang | Jalur `verse` tidak diubah; test regresi |
| Performa PageView 604 halaman | Rendah | `PageView.builder` (lazy), cache LRU |

---

## 10. Verifikasi sebelum mulai (wajib)

Sebelum menulis kode, pastikan:

1. `pageNumber` dari API untuk **Al-Fatihah** = 1, dan **Al-Baqarah:1** = 2.
2. Halaman yang memuat dua surah teridentifikasi benar (mis. 1:7 + 2:1).
3. Jumlah halaman unik maksimum = 604.
4. Jumlah ayat total = 6236.

Kalau salah satu tidak cocok, **hentikan** dan selaraskan dulu dengan BE —
jangan lanjut ke tahap 2.

Cara cek cepat: ambil `pageNumber` seluruh ayat dari beberapa surah
(1, 2, 18, 36, 114), lalu bandingkan dengan mushaf Madinah.

### 10.1 Hasil verifikasi awal (2026-11-01)

Tiga sampel dari kontrak API dibandingkan dengan mushaf Madinah standar:

| Ayat | `pageNumber` API | Mushaf Madinah | Hasil |
|---|---|---|---|
| `1:1` | 1 | 1 | ✅ cocok |
| `2:142` | 22 | 22 | ✅ cocok |
| `2:286` | 49 | 49 | ✅ cocok |

**Kesimpulan:** `pageNumber` API konsisten dengan mushaf Madinah standar untuk
sampel yang tersedia. Ini menurunkan risiko §9 "pageNumber tidak cocok" dari
**Tinggi** menjadi **Rendah**.

**Catatan jujur:** ini baru 3 titik sampel. Verifikasi menyeluruh (604 halaman)
belum dilakukan dan tetap disarankan sebelum rilis — terutama untuk memastikan
tidak ada halaman kosong atau lompatan nomor.

---

## 11. Definisi Selesai (MVP)

- [ ] `readerMode == 'mushaf'` menampilkan reader halaman, bukan daftar ayat.
- [ ] 604 halaman dapat dinavigasi (swipe + lompat surah).
- [ ] Halaman lintas surah (mis. 1→2) tampil utuh dalam satu halaman.
- [ ] Terjemahan & transliterasi tidak tampil.
- [ ] Font & ukuran mengikuti preferensi pengguna.
- [ ] Mode `verse` tidak berubah (semua test lama tetap hijau).
- [ ] Pilihan mode tersimpan dan dipulihkan setelah app dibuka ulang.

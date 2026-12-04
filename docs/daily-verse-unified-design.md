# Ayat Harian — Satu Sumber

Status: desain disetujui secara teknis oleh Sanad dan Wajh. Menunggu keputusan owner soal ukuran pool notifikasi.

## Masalah sekarang

Kartu Ayat Harian di home masih hardcode (`inspiration_card.dart`), widget layar utama punya 8 ayat sendiri (sebagian di luar katalog: 1:1, 21:107, 57:4), notifikasi harian memilih dari pool 5.161 ayat, dan fitur Inspiration punya katalog 120 ayat. Satu user bisa melihat dua "ayat hari ini" yang berbeda.

## Keputusan

1. **Satu catatan per tanggal.** Tabel `daily_verses` (verse_date sebagai primary key) menjadi satu-satunya catatan ayat hari ini. Yang dibekukan adalah **pilihan**, bukan teks: `verse_id` + `selection_algo`.
2. **Algoritma.** `inspiration_rotation_v1` (turunan `PoolIndexForDate`), pool = katalog Inspiration. Baris lama tidak pernah di-update/dihapus; hanya tanggal kosong yang di-claim.
3. **Tanggal mengikuti zona waktu pembaca** (`X-Timezone`, pola BR-NOTIF-6). Satu tanggal kalender = satu ayat untuk semua orang; dua orang di zona berbeda bisa melihat ayat berbeda pada saat yang sama.
4. **Teks dirender saat baca**, per bahasa (33 Kemenag / 20 Saheed). Bukan disimpan sebagai teks satu bahasa — ini juga memperbaiki push berbahasa Inggris yang sekarang keluar dalam bahasa Indonesia.
5. **Claim di job, bukan di GET.** Endpoint daily hanya membaca. Pola claim yang ada: `INSERT ... ON CONFLICT DO NOTHING` lalu baca ulang baris pemenang.
6. **Push dipotong, pool tidak difilter.** Semua 120 ayat tetap masuk pool. Teks push dipotong rune-safe di batas kalimat/kata, ~160–170 karakter, diakhiri elipsis, disimpan di `push_body`. Kartu, halaman, dan endpoint tetap teks penuh.
7. **Kategori notifikasi tetap `hikmah`** + tambah field slug. Mengganti nama kategori akan merusak tombol matikan notifikasi dan riwayat di app versi lama.
8. **Isolasi domain.** Notification memakai port kecil (`DailyVersePicker`) yang diimplementasikan adapter di atas katalog Inspiration; notification tidak mengimpor domain Inspiration.
9. **Tanpa footnote.** Endpoint daily tidak mengirim `footnotes` dan tidak menempelkannya ke body.
10. **Label dari server.** `reference` dan `positionLabel` disusun dari baris beku yang sama dengan `verseKey`, bukan dirakit ulang di app, supaya kartu, widget, dan push identik.

## Kontrak endpoint (usulan)

```
GET /api/v1/inspiration/daily?lang=id
Header opsional: X-Timezone, Accept-Language
→ data: {
    verseDate, verseKey, categorySlug,
    surahName, surahNameArabic, surahNumber, verseNumber,
    positionLabel, reference,
    textUthmani, translation,
    translationResource: { resourceId, language, attribution }
  }
```

Publik, rate-limited, cache per `verse_date` + lang + `quran:content_version`.

## App

Satu service harian dipakai kartu home dan widget layar utama: fetch endpoint, cache persisten per tanggal + bahasa, ayat cadangan yang dibundel hanya dipakai bila belum pernah ada jaringan. Tap kartu → `/inspiration`.

## Terbuka

- Ukuran pool: 120 ayat kurasi (ulang tiap ~4 bulan) vs notifikasi tetap pool besar (kartu dan push bisa beda ayat).

## Catatan data

- Terjemahan di `quran.translations` sudah bersih: 0 baris mengandung tag/entitas HTML (dicek langsung ke Postgres lokal). Penanda catatan kaki dibuang saat build dan disimpan di kolom `footnotes`.
- Teks Arab yang dipakai katalog adalah `text_uthmani` (bersih), bukan `text_uthmani_tajweed`.
- 29 dari 120 ayat punya terjemahan >300 karakter; 68 di antaranya >180 karakter.

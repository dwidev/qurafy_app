# Inspiration — Draft Konten & Spesifikasi (untuk direview owner)

Status: draft, belum masuk kode. Sumber teks ayat: tabel Quran (Kemenag ID / Saheeh EN).
Draft referensi di bawah sudah dicocokkan dengan terjemahan Kemenag (resource 33) lewat API Qur'an.

## Ringkasan keputusan

- Data katalog di backend sebagai seed file (embed), disajikan API. Tanpa CRUD, tanpa migrasi tabel.
- 12 kategori, 10 ayat per kategori = 120 ayat.
- Judul & deskripsi kategori dua bahasa (ID/EN), mengikuti bahasa app.
- Cover: foto stok berlisensi, dibundel di app, dipetakan lewat `slug`.
- Detail: Arab + terjemahan + referensi, tap ke Reader, share kartu gambar.
- Parallax pada header detail. Tanpa pencarian. Cache in-memory.

## Bentuk seed yang diusulkan

```yaml
- slug: patience
  title: { id: Sabar, en: Patience }
  description: { id: "...", en: "..." }
  cover: patience
  verses: ["2:153", "2:45", ...]
```

Teks ayat tidak disalin ke seed. `note` per ayat TIDAK masuk seed untuk MVP — catatan di tabel bawah hanya untuk review konten. Seed disimpan sebagai JSON (`internal/inspiration/catalog/categories.json`, `go:embed`) supaya tidak menambah dependency YAML.

Validasi saat startup (gagal start kalau salah): 12 kategori, slug unik, tepat 10 key per kategori, format `surah:ayah`, title/description id+en ada, cover terisi. Setelah pool DB siap: cek semua key ada di `quran.verses`; key hilang = gagal start dengan nama key-nya.

## Kontrak API (final usulan)

Envelope standar: `{"code":"200","message":"success","data":...}`.

```
GET /inspiration/categories?lang=id
→ data: [{ slug, title, description, quoteCount, coverAsset }]

GET /inspiration/categories/{slug}?lang=id
→ data: {
    slug, title, description,
    translationResource: { resourceId, language, attribution },
    verses: [
      { verseKey, surahName, surahNameArabic, surahNumber,
        verseNumber, positionLabel, textUthmani, translation, reference }
    ]
  }
```

- `translation` mengikuti `lang` (33 Kemenag / 20 Saheed); atribusi dikirim sekali di `translationResource`.
- `lang` hanya `id`/`en`; kosong → `Accept-Language` → `user_settings.language`.
- Urutan ayat mengikuti urutan seed (query `ANY` tidak menjamin urutan, sort di Go).


## Daftar kategori

| # | slug | ID | EN | Inti |
|---|---|---|---|---|
| 1 | patience | Sabar | Patience | Menahan diri dan tetap taat saat keadaan berat atau lambat berubah. |
| 2 | gratitude | Syukur | Gratitude | Menyadari nikmat Allah dan memakainya untuk ketaatan. |
| 3 | faith | Iman | Faith | Keyakinan kepada Allah, malaikat, kitab, rasul, dan hari akhir yang tampak dalam sikap. |
| 4 | kindness | Kebaikan | Kindness | Berbuat baik kepada orang tua, kerabat, tetangga, dan siapa pun, termasuk menahan amarah. |
| 5 | forgiveness | Ampunan | Forgiveness | Meminta ampun kepada Allah dan memaafkan kesalahan orang lain. |
| 6 | perseverance | Keteguhan | Perseverance | Teguh di jalan yang benar dan terus berusaha saat jalan terasa panjang. |
| 7 | knowledge | Ilmu | Knowledge | Mencari, memahami, dan mengamalkan ilmu; bertanya kepada yang berilmu. |
| 8 | prayer-worship | Salat & Ibadah | Prayer & Worship | Salat dan ibadah sebagai poros hubungan dengan Allah. |
| 9 | hope-trust | Harap & Tawakal | Hope & Trust | Berharap rahmat, berdoa, dan bertawakal tanpa berputus asa. |
| 10 | repentance | Taubat | Repentance | Kembali kepada Allah, memohon ampun, dan memperbaiki diri. |
| 11 | charity | Sedekah | Charity | Memberi dari rezeki, tersembunyi maupun terang, untuk yang membutuhkan. |
| 12 | hardship-relief | Ujian & Kelapangan | Hardship & Relief | Ujian hidup dan janji kelapangan; sikap yang dianjurkan saat ditimpa. |

Pagar kurasi: Patience = sikap menahan diri; Perseverance = terus melangkah; Hardship = kondisi ujian dan janji kelapangan. Ayat boleh mirip tema, tapi tidak boleh dipakai di dua kategori sekaligus.

## 1. patience — Sabar

Menahan diri dan tetap taat saat keadaan berat atau lambat berubah.

| Ayat | Ringkasan |
|---|---|
| 2:45 | Sabar dan salat sebagai penolong |
| 2:153 | Allah beserta orang-orang yang sabar |
| 3:200 | Bersabar, kuatkan kesabaran, tetap siaga |
| 8:46 | Jangan berselisih; bersabarlah, Allah bersama yang sabar |
| 11:115 | Allah tidak menyia-nyiakan pahala orang yang berbuat baik |
| 13:24 | Salam penghormatan karena kesabaran |
| 16:96 | Yang di sisi Allah kekal; pahala sabar lebih baik |
| 16:127 | Kesabaran datang dengan pertolongan Allah |
| 39:10 | Pahala orang sabar disempurnakan tanpa batas |
| 103:3 | Saling menasihati dalam kesabaran |

## 2. gratitude — Syukur

Menyadari nikmat Allah dan memakainya untuk ketaatan.

| Ayat | Ringkasan |
|---|---|
| 2:152 | Ingat kepada-Ku, bersyukurlah, jangan ingkar |
| 2:172 | Makan rezeki yang baik dan bersyukur |
| 14:7 | Syukur menambah nikmat |
| 16:18 | Nikmat Allah tak terhitung |
| 16:114 | Rezeki halal dan syukur |
| 27:19 | Doa Sulaiman agar tetap bersyukur |
| 27:40 | Karunia sebagai ujian: bersyukur atau ingkar |
| 31:12 | Hikmah Lukman: bersyukur untuk kebaikan diri sendiri |
| 39:66 | Sembah Allah dan jadilah orang bersyukur |
| 55:13 | Nikmat Tuhan mana yang didustakan |

## 3. faith — Iman

Keyakinan kepada Allah, malaikat, kitab, rasul, dan hari akhir yang tampak dalam sikap.

| Ayat | Ringkasan |
|---|---|
| 2:2 | Alquran petunjuk bagi yang bertakwa |
| 2:177 | Hakikat kebajikan dan iman yang benar |
| 2:285 | Iman kepada Allah, malaikat, kitab, rasul |
| 3:173 | Ucapan orang beriman: cukuplah Allah |
| 4:136 | Tetaplah beriman, jangan tersesat |
| 8:2 | Hati bergetar dan iman bertambah saat ayat dibaca |
| 9:51 | Tidak ada yang menimpa kecuali ketetapan Allah |
| 23:1 | Beruntunglah orang-orang beriman |
| 49:15 | Iman yang benar: tidak ragu, berjuang dengan harta dan jiwa |
| 57:28 | Takwa dan iman kepada rasul mendatangkan rahmat |

## 4. kindness — Kebaikan

Berbuat baik kepada orang tua, kerabat, tetangga, dan siapa pun, termasuk menahan amarah.

| Ayat | Ringkasan |
|---|---|
| 2:83 | Berbuat baik kepada orang tua, kerabat, yatim, miskin; bertutur baik |
| 2:195 | Berbuat baik; Allah menyukai orang yang berbuat baik |
| 3:134 | Berinfak, menahan amarah, memaafkan |
| 4:36 | Berbuat baik kepada orang tua, kerabat, tetangga, teman, musafir |
| 16:90 | Adil, kebajikan, memberi kepada kerabat; larangan keji |
| 25:63 | Hamba Allah berjalan rendah hati, menjawab kebodohan dengan salam |
| 28:77 | Berbuat baik sebagaimana Allah berbuat baik |
| 41:34 | Tolak kejahatan dengan cara yang lebih baik |
| 55:60 | Balasan kebaikan adalah kebaikan |
| 90:14 | Memberi makan pada hari kelaparan |

## 5. forgiveness — Ampunan

Meminta ampun kepada Allah dan memaafkan kesalahan orang lain.

| Ayat | Ringkasan |
|---|---|
| 2:263 | Perkataan baik dan maaf lebih baik dari sedekah yang menyakiti |
| 3:135 | Segera ingat Allah dan memohon ampun setelah salah |
| 4:149 | Memaafkan kesalahan orang lain; Allah Maha Pemaaf |
| 7:199 | Jadilah pemaaf, suruh yang makruf, abaikan yang bodoh |
| 15:85 | Maafkan dengan cara yang baik |
| 24:22 | Memaafkan dan berlapang dada; suka jika Allah mengampuni |
| 39:53 | Jangan berputus asa dari rahmat; Allah mengampuni semuanya |
| 42:25 | Allah menerima tobat dan memaafkan kesalahan |
| 43:89 | Berpaling dengan salam |
| 64:14 | Memaafkan keluarga yang menjadi ujian |

## 6. perseverance — Keteguhan

Teguh di jalan yang benar dan terus berusaha saat jalan terasa panjang.

| Ayat | Ringkasan |
|---|---|
| 2:286 | Allah tidak membebani di luar kesanggupan |
| 3:139 | Jangan lemah dan jangan bersedih; kamu yang paling tinggi |
| 11:112 | Tetap di jalan yang benar sebagaimana diperintahkan |
| 13:11 | Allah mengubah keadaan kaum setelah mereka mengubah dirinya |
| 15:99 | Sembah Tuhanmu sampai keyakinan datang |
| 20:132 | Perintahkan keluarga salat dan bersabar dalam mengerjakannya |
| 29:69 | Yang berjuang di jalan Kami akan ditunjukkan jalan |
| 41:30 | Beristiqamah; malaikat menenangkan |
| 42:15 | Serulah dan tetaplah di jalan yang diperintahkan |
| 46:13 | Istiqamah: tidak khawatir dan tidak bersedih |

## 7. knowledge — Ilmu

Mencari, memahami, dan mengamalkan ilmu; bertanya kepada yang berilmu.

| Ayat | Ringkasan |
|---|---|
| 2:269 | Hikmah diberikan kepada siapa yang dikehendaki |
| 3:190 | Tanda-tanda kebesaran Allah bagi orang berakal |
| 16:43 | Bertanyalah kepada orang berpengetahuan |
| 17:36 | Jangan ikuti yang tidak diketahui; semua akan dipertanggungjawabkan |
| 20:114 | Doa menambah ilmu |
| 35:28 | Yang takut kepada Allah adalah para ulama |
| 39:9 | Sama kah orang berilmu dan tidak berilmu |
| 58:11 | Allah mengangkat derajat orang beriman dan berilmu |
| 96:1 | Bacalah dengan nama Tuhanmu |
| 96:4 | Allah mengajar manusia dengan pena |

## 8. prayer-worship — Salat & Ibadah

Salat dan ibadah sebagai poros hubungan dengan Allah.

| Ayat | Ringkasan |
|---|---|
| 2:238 | Pelihara semua salat dan salat wusta |
| 6:162 | Salat, ibadah, hidup, dan mati untuk Allah |
| 14:40 | Doa agar keluarga tetap mendirikan salat |
| 17:78 | Waktu salat sejak matahari tergelincir sampai gelap |
| 20:14 | Salat untuk mengingat Allah |
| 29:45 | Salat mencegah dari perbuatan keji dan mungkar |
| 31:17 | Perintah salat, amar makruf, sabar |
| 51:56 | Jin dan manusia diciptakan untuk beribadah |
| 73:20 | Perintah salat, zakat, dan memohon ampun |
| 87:15 | Mengingat nama Tuhan lalu salat |

## 9. hope-trust — Harap & Tawakal

Berharap rahmat, berdoa, dan bertawakal tanpa berputus asa.

| Ayat | Ringkasan |
|---|---|
| 2:186 | Allah dekat dan mengabulkan doa |
| 2:216 | Boleh jadi yang tidak disukai itu baik bagimu |
| 3:159 | Setelah bertekad, bertawakallah |
| 7:156 | Rahmat Allah meliputi segala sesuatu |
| 12:87 | Jangan berputus asa dari rahmat Allah |
| 13:28 | Hati tenteram dengan mengingat Allah |
| 33:3 | Bertawakallah; cukuplah Allah sebagai pemelihara |
| 40:60 | Berdoalah, niscaya Aku perkenankan |
| 57:23 | Tidak bersedih atas yang luput, tidak terlalu gembira atas yang diberi |
| 65:3 | Barang siapa bertawakal, Allah mencukupkan keperluannya |

## 10. repentance — Taubat

Kembali kepada Allah, memohon ampun, dan memperbaiki diri.

| Ayat | Ringkasan |
|---|---|
| 2:222 | Allah menyukai orang yang bertobat dan menyucikan diri |
| 3:89 | Tobat setelah kesalahan, lalu memperbaiki diri |
| 4:110 | Memohon ampun setelah berbuat salah |
| 6:54 | Rahmat Allah bagi yang bertobat dan memperbaiki diri |
| 11:3 | Mohon ampun dan bertobat kepada-Nya |
| 20:82 | Maha Pengampun bagi yang bertobat, beriman, berbuat kebajikan |
| 25:70 | Kejahatan diganti dengan kebaikan |
| 39:54 | Kembalilah kepada Tuhanmu dan berserah diri |
| 66:8 | Tobat yang semurni-murninya |
| 71:10 | Mohon ampun kepada Tuhanmu |

## 11. charity — Sedekah

Memberi dari rezeki, tersembunyi maupun terang, untuk yang membutuhkan.

| Ayat | Ringkasan |
|---|---|
| 2:245 | Meminjami Allah dengan pinjaman yang baik |
| 2:261 | Perumpamaan biji yang menumbuhkan tujuh tangkai |
| 2:267 | Infakkan sebagian hasil usaha yang baik |
| 2:271 | Sedekah tersembunyi lebih baik bagi orang fakir |
| 2:274 | Berinfak malam dan siang, sembunyi maupun terang |
| 3:92 | Kebajikan dengan menginfakkan yang dicintai |
| 9:60 | Sasaran zakat |
| 57:18 | Sedekah dilipatgandakan balasannya |
| 63:10 | Infakkan sebelum kematian datang |
| 76:8 | Memberi makan kepada miskin, yatim, dan tawanan |

## 12. hardship-relief — Ujian & Kelapangan

Ujian hidup dan janji kelapangan; sikap yang dianjurkan saat ditimpa.

| Ayat | Ringkasan |
|---|---|
| 2:155 | Ujian berupa ketakutan, kelaparan, kekurangan; kabar gembira bagi yang sabar |
| 2:156 | Ucapan orang yang ditimpa musibah |
| 2:157 | Ampunan, rahmat, dan petunjuk bagi mereka |
| 2:214 | Cobaan umat terdahulu; pertolongan Allah dekat |
| 3:186 | Diuji dengan harta dan diri; bersabar dan bertakwa |
| 12:86 | Yakub mengadukan kesusahan hanya kepada Allah |
| 21:83 | Doa Ayub saat ditimpa penyakit |
| 29:2 | Iman pasti diuji |
| 65:7 | Allah memberi kelapangan setelah kesempitan |
| 94:5 | Bersama kesulitan ada kemudahan |

## Catatan teknis hasil rapat (Sanad)

- Bukan pakai handler Quran yang ada (per surah/juz/halaman). Reuse `ListVerseTranslationsByKeys` sebagai acuan, lalu tambah satu query `ListVersesByKeys` dari `quran.v_verses` (`WHERE verse_key = ANY($1)`) untuk 10 ayat + dua terjemahan sekaligus.
- Domain Inspiration punya port kecil (`InspirationVerseReader`), adapter di `internal/adapter`; jangan import repository Quran langsung.
- Nama surah dari `pkg/quran.SurahByNumber`, bukan join.
- Tanpa pagination/total untuk 12×10.
- Effort backend ±2 hari; risiko utama drift katalog saat `quran_sync` berubah — mitigasi validasi startup dan cache dibangun ulang saat content version berubah.

## Catatan teknis hasil rapat (Wajh)

- Reuse: `QfSurfaceCard`, `QfSectionLabel`, `QfShimmer`, `QfErrorView`; grid 2 kolom dibuat lokal di fitur.
- Detail tidak memakai `QfVerseCard` (berat). Kartu baca-saja: Arab `typography.arabic`, terjemahan `typography.body`, referensi `caption`.
- Parallax: `CustomScrollView` + `SliverAppBar` (pinned, stretch) + `FlexibleSpaceBar` + `Image.asset`; tidak perlu ScrollController manual.
- Foto cover: sisi panjang maksimal 1080 px (WebP/JPG), decode dengan `cacheWidth`/`cacheHeight` sesuai devicePixelRatio, `RepaintBoundary`, `precacheImage` saat buka detail.
- Reader: `/quran/reader?surahName=&chapter=&initialVerse=`; pecah `verseKey` `"2:153"` → chapter 2, initialVerse 153. Pakai `push`.
- Share: `ShareCardVerseData` lewat `AppRouter.shareCardPath`; tidak ada kartu share baru.
- Cache: `QurafyInMemoryCacheManager` dengan key `inspiration:categories:{lang}` dan `inspiration:category:{slug}:{lang}`; TTL 1 jam.
- Kontrak perlu tambahan: `surahNameArabic` dan `positionLabel` (dipakai share card), serta penegasan bahwa `translation` mengikuti `lang` (resource 33/20).

## Yang belum diputuskan / perlu dicek

- Cover 12 foto: foto stok pilihan gue ditolak owner. Owner akan menyediakan sendiri. Sementara kartu memakai gradient fallback dari `errorBuilder`. Folder `assets/images/inspiration/` tetap terdaftar di pubspec; cukup taruh file `{slug}.jpg` (sisi panjang 1080 px) tanpa ubah kode.
- Penempatan menu Dashboard: ikon dan label akhir.
- Terjemahan Inggris kategori/deskripsi: perlu ditulis saat seed dibuat.
- Ayat `96:1` dan `96:4` satu surat berurutan; kalau terasa dobel, bisa ganti salah satunya.
- `2:222` konteks ayatnya tentang haid; dipakai karena penutupnya menyebut tobat. Bisa diganti kalau dianggap kurang pas untuk kartu inspirasi.

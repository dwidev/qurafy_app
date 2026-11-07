# Spec: Reader Tajwid (Al-Qur'an Berwarna)

Status: **Draft untuk review** — belum diimplementasikan.
Terakhir diperbarui: 2026-11-07 (format markup **terverifikasi** ke data asli, §3.4).

Dokumen ini menjelaskan rancangan **satu widget** yang merender bacaan Al-Qur'an
dengan **pewarnaan tajwid** (color-coded tajweed), memanfaatkan data
`textUthmaniTajweed` yang **sudah tersedia** di API tapi **belum pernah dirender**.

Fokus dokumen: bagaimana satu widget (`QfTajweedText`) mem-parse markup tajwid
dan mewarnainya, tanpa mengubah backend untuk tahap pertama.

---

## 1. Ringkasan

| Aspek | Keputusan |
|---|---|
| Sumber data | **Level ayat** — `Verse.textUthmaniTajweed` (sudah di API §2.3/§2.4, sudah di-parse model) |
| Perubahan BE | **Tidak ada** untuk MVP |
| Mode | **Opt-in** — pengguna menyalakan "Mode tajwid" via toggle; default tetap tinta hitam |
| Palet | **Warna tajwid standar** (semantik), bukan dekorasi — lihat §4 |
| Render | Satu widget `QfTajweedText` → `Text.rich` dengan `TextSpan` berwarna per aturan |
| Cakupan mode | **Verse mode** saja. Mushaf mode ditunda (lihat §8.3) |
| Word-level | **Roadmap** — butuh BE ekspos tajwid per kata (lihat §10) |

Tujuan widget: teks Arab yang sama, dengan huruf/kata yang terkena aturan
tajwid diberi warna berbeda agar mudah dibaca saat tilawah. Harakat tetap
terbaca normal; warna adalah **lapisan penegas**, bukan pengganti harakat.

---

## 2. Kondisi sekarang

| Komponen | Kondisi |
|---|---|
| `Verse.textUthmaniTajweed` | **Ada** di entity (`lib/features/quran/domain/entities/verse.dart:107`) |
| Parsing di `VerseModel.fromJson` | **Ada** (`lib/features/quran/data/models/verse_model.dart:148,196`) |
| Rendering tajwid | **Tidak ada** — field dibiarkan tanpa dipakai |
| `words[].textUthmaniTajweed` | **Tidak ada** di kontrak `words[]` (§2.3 hanya `textImlaei` + `textIndopak`) |
| Data per kata di Content Sync | **Ada** (`text_uthmani_tajweed` level `word` — §2.3 tabel varian), tapi belum diekspos API |

Kesimpulan: **tidak ada yang perlu diubah di lapisan data/model** untuk MVP
ayat-level. Pekerjaan murni di **parser + widget + integrasi render**.

---

## 3. Format markup tajwid

### 3.1 Bentuk payload (TERVERIFIKASI)

`textUthmaniTajweed` berisi teks Arab yang diselingi tag `<rule>`. Contoh asli
dari database lokal (`quran.verses`, sudah di-sync dari Content Sync):

```
1:1   بِسۡمِ <rule class=ham_wasl>ٱ</rule>للَّهِ <rule class=ham_wasl>ٱ</rule><rule class=laam_shamsiyah>ل</rule>رَّحۡمَ<rule class=madda_normal>ـٰ</rule>نِ <rule class=ham_wasl>ٱ</rule><rule class=laam_shamsiyah>ل</rule>رَّح<rule class=madda_permissible>ِي</rule>مِ
2:1   ا<rule class=madda_necessary>لٓ</rule><rule class=madda_necessary>مٓ</rule>
109:1 قُلۡ يَ<rule class=madda_obligatory_mottasel>ـٰٓ</rule>أَيُّهَا <rule class=ham_wasl>ٱ</rule>لۡكَ<rule class=madda_normal>ـٰ</rule>فِر<rule class=madda_permissible>ُو</rule>نَ
```

Aturan:

- Tag pembuka `<rule class=NAMA>` dan penutup `</rule>`.
- Nilai `class` **tanpa tanda kutip** (terverifikasi: 0 kejadian `class="..."`).
- **Tidak ada** `<span>` maupun `<tajweed>` di data (0 kejadian).
- **Tidak ada** penanda nomor ayat di `textUthmaniTajweed` — penanda `end`
  difilter saat build (lihat `build/verses.go`, CTE `kata` memakai
  `char_type_name = 'word'`).
- Teks di luar tag apa pun = tinta biasa (`ink`).
- Markup **datar** (tidak bersarang): setiap tag membungkus satu rentang huruf
  bersambung.

### 3.2 Kenapa `<rule>`, bukan `<tajweed>`

Dua sumber Quran Foundation memakai tag yang berbeda:

| Sumber | Tag | Dipakai Qurafy? |
|---|---|---|
| **Content Sync** (`apis.quran.foundation/content/api/v4`, snapshot `quran_core:1` word `text_uthmani_tajweed`) | `<rule class=…>` | ✅ **Ya** — inilah yang di-sync dan disimpan |
| **API publik** (`api.quran.foundation` v4, field `text_uthmani_tajweed` level verse) | `<tajweed class=…>` | ❌ Tidak — Qurafy tidak memakai API publik untuk konten |

`docs/api-contract.md` §2.3 sudah benar menulis `<rule class=…>`. Asumsi
`<tajweed>` yang muncul dari dokumentasi API publik **tidak berlaku** untuk data
Qurafy. Parser tetap dibuat toleran terhadap keduanya (satu alternasi regex,
biaya nol) sebagai jaring pengaman bila QF kelak menyeragamkan formatnya.

### 3.3 Daftar kelas aturan & pemetaan warna (TERVERIFIKASI)

18 kelas aturan persis, diekstrak dari seluruh `quran.verses` (distinct +
hitungan kemunculan), plus satu **pembungkus** `custom-alef-maksora` yang
bukan aturan tajwid. Kelas tak dikenal diperlakukan sebagai tinta biasa.

| Kelas (`class`) | Hitungan | Nama aturan | Grup token §4 |
|---|---|---|---|
| `ham_wasl` | 13.252 | Hamzatul Wasl (tidak dibaca di awal) | `silent` |
| `slnt` | 4.159 | Huruf diam (tidak dibaca) | `silent` |
| `laam_shamsiyah` | 2.608 | Lam Syamsiyah (tidak dibaca) | `silent` |
| `madda_normal` | 9.028 | Mad Thabi'i | `madd` |
| `madda_permissible` | 4.541 | Mad Jaiz | `madd` |
| `madda_necessary` | 143 | Mad Lazim | `maddLazim` |
| `madda_obligatory_mottasel` | 2.678 | Mad Wajib Muttasil | `maddWajib` |
| `madda_obligatory_monfasel` | 2.488 | Mad Jaiz Munfasil | `madd` |
| `ghunnah` | 4.919 | Ghunnah (dengung) | `ghunnah` |
| `qalaqah` | 3.834 | Qalqalah (mantul) | `qalqalah` |
| `ikhafa` | 8.531 | Ikhfa Haqiqi | `ikhfa` |
| `ikhafa_shafawi` | 992 | Ikhfa Syafawi | `ikhfa` |
| `iqlab` | 1.053 | Iqlab | `iqlab` |
| `idgham_ghunnah` | 7.866 | Idgham Bighunnah | `idghamBighunnah` |
| `idgham_wo_ghunnah` | 2.072 | Idgham Bilaghunnah | `idghamBilaghunnah` |
| `idgham_shafawi` | 1.664 | Idgham Syafawi | `idghamBighunnah` |
| `idgham_mutajanisayn` | 58 | Idgham Mutajanisayn | `idghamBilaghunnah` |
| `idgham_mutaqaribayn` | 13 | Idgham Mutaqaribayn | `idghamBilaghunnah` |

> **Pembungkus `custom-alef-maksora`** muncul **bersarang** di dalam
> `madda_normal` — bentuknya `<rule class=madda_normal><rule
> class=custom-alef-maksora>ٰ</rule></rule>`. Ia hanya petunjuk bentuk huruf
> (alef kecil), bukan aturan tajwid, jadi dibuang oleh parser sebelum scan
> (lihat §7.2). Parser tetap toleran `madda_obligatory` tunggal (nama publik
> API) sebagai jaring pengaman.

### 3.4 Hasil verifikasi (2026-11-07)

Dilakukan langsung terhadap database lokal yang sudah ter-sync:

1. **Nama tag** = `<rule>` (0 `<tajweed>`, 0 `<span>`). ✅
2. **`class`** tanpa kutip (0 kejadian `class="..."`). ✅
3. **Daftar kelas** = 18 kelas di §3.3. ✅
4. **Nomor ayat** = tidak ada di `textUthmaniTajweed` (difilter di build). ✅
5. **Kelengkapan** = 6.236/6.236 ayat terisi; ~63 ayat (≈1%) murni teks tanpa
   tag apa pun → parser harus aman terhadap input tanpa markup.
6. **Entitas HTML** = 1 ayat (32:3) memuat `&gt;` di tengah teks → parser wajib
   men-decode/strip entitas, lihat §7.2.

---

## 4. Palet warna tajwid (TajweedColors)

Warna tajwid bersifat **fungsional-semantik**, bukan dekorasi, dan hanya aktif
saat mode tajwid menyala. Karena itu ia adalah **set token terpisah**
(`TajweedColors` sebagai `ThemeExtension`), bukan tambahan ke palet dasar
`QurafyColors`.

Satu token per kelompok aturan, masing-masing punya warna sendiri agar rapi
untuk belajar (madd dan idgham dipecah sesuai pemicunya):

| Token | Light | Dark | Dipakai untuk |
|---|---|---|---|
| `silent` | `#9CA3AF` | `#6B7280` | `ham_wasl`, `slnt`, `laam_shamsiyah` |
| `red` | `#E0303A` | `#F08A90` | `idgham_wo_ghunnah`, `idgham_mutajanisayn`, `idgham_mutaqaribayn` |
| `pink` | `#D6338A` | `#F08CC0` | `idgham_ghunnah`, `idgham_shafawi`, `ghunnah`, `madda_necessary` |
| `blue` | `#1A62B5` | `#7FB0E8` | `iqlab`, `madda_obligatory_mottasel` |
| `green` | `#1B7A3E` | `#6FC48A` | `ikhafa`, `ikhafa_shafawi`, `madda_normal`, `madda_permissible`, `madda_obligatory_monfasel` |
| `purple` | `#7A2A6B` | `#C98FBD` | `qalaqah` |

> **Kontras:** pilih nilai light/dark di atas sebagai titik awal, lalu pastikan
> tiap warna ≥ 4.5:1 terhadap `paper`/`surface` pada tema masing-masing sebelum
> rilis. Warna `silent` boleh lebih rendah kontras (sengaja "redup" karena
> hurufnya tidak dibaca), tapi tetap ≥ 3:1.

**Prinsip desain:**

- Mode tajwid OFF → seluruh teks `ink`, persis perilaku sekarang.
- Mode tajwid ON → huruf bertanda tajwid diwarnai; huruf biasa tetap `ink`.
- Tidak ada warna tajwid di luar teks Arab (tidak dipakai untuk chip, border,
  tombol, atau elemen UI lain). `qalqalah` (ungu) di sini **bukan** status
  error/danger — ia warna huruf, bukan warna UI.

---

## 5. Desain widget

### 5.1 API widget `QfTajweedText`

Satu widget presentasional murni, tanpa state, tanpa HTTP:

```dart
/// Merender teks Al-Qur'an dengan pewarnaan tajwid dari markup `textUthmaniTajweed`.
class QfTajweedText extends StatelessWidget {
  final String tajweedText;      // raw textUthmaniTajweed
  final String fallbackText;     // teks bersih bila markup kosong/rusak
  final TextStyle? baseStyle;    // gaya dasar (font/size/height), warna diabaikan
  final QurafyColors colors;     // untuk tinta default (ink) & accent
  final TajweedColors tajweedColors;
  final bool enabled;            // false → render fallbackText polos

  const QfTajweedText({...});
}
```

Perilaku:

- `enabled == false` → render `Text(fallbackText, style: baseStyle)` (tidak
  menyentuh parser sama sekali).
- `tajweedText` kosong/null → render `fallbackText`.
- Parser gagal total (markup rusak) → render `fallbackText` (jangan throw).

### 5.2 Parser `TajweedParser`

Pure Dart, tanpa Flutter — ditaruh di `lib/features/quran/domain/utils/`
(berdampingan dengan `surah_bismillah_helper.dart`). Output berupa daftar token:

```dart
enum TajweedRule {
  silent,
  idghamBilaghunnah,
  idghamBighunnah,
  ghunnah,
  maddLazim,
  iqlab,
  maddWajib,
  ikhfa,
  madd,
  qalqalah,
}

class TajweedToken {
  final String text;
  final TajweedRule? rule;   // null = teks biasa (ink)
  const TajweedToken(this.text, this.rule);
}

class TajweedParser {
  static List<TajweedToken> parse(String source);
}
```

Pemetaan `class` → `TajweedRule` ada di satu fungsi `_ruleFor(String cls)` di
file yang sama, sehingga tabel §3.3 punya satu sumber di kode.

---

## 6. Arsitektur & penempatan file

```
lib/
├── core/
│   ├── design_system/
│   │   └── tajweed_colors.dart        # TajweedColors ThemeExtension (§4)
│   └── widgets/
│       └── reader/
│           └── qf_tajweed_text.dart   # QfTajweedText (§5.1)
├── features/
│   └── quran/
│       ├── domain/
│       │   └── utils/
│       │       └── tajweed_parser.dart # TajweedParser + TajweedToken (§5.2)
│       └── presentation/
│           └── (integrasi render + toggle, §8)
```

| File | Jenis | Status |
|---|---|---|
| `lib/core/design_system/tajweed_colors.dart` | Baru — `TajweedColors` (`ThemeExtension`) | buat |
| `lib/core/design_system/theme.dart` | Ubah — daftarkan `TajweedColors` ke `ThemeData.extensions` | edit |
| `lib/core/widgets/reader/qf_tajweed_text.dart` | Baru — `QfTajweedText` | buat |
| `lib/features/quran/domain/utils/tajweed_parser.dart` | Baru — parser + token | buat |
| `lib/core/widgets/qf_verse_card.dart` | Ubah — cabang render tajwid (§8.1) | edit |
| `lib/core/widgets/reader/verse/qf_verse_list_view.dart` | Ubah — teruskan `textUthmaniTajweed` + flag ke kartu | edit |
| Reader shell / app bar | Ubah — toggle "Mode tajwid" (§8.2) | edit |

**Alasan `QfTajweedText` di `core/widgets/`:** widget ini akan dipakai oleh
lebih dari satu mode reader (verse sekarang, mushaf nanti), dan merupakan
primitive render teks Arab — sama seperti `QfFlowingWord` yang sudah di sana.
**Alasan parser di `domain/utils/`:** pure Dart, tidak tergantung Flutter,
dipisah agar bisa di-unit-test tanpa widget.

**Keputusan penempatan di `QfVerseCard`:** pewarnaan tajwid **menggantikan**
jalur render kata-per-kata (`QfFlowingWord`) saat mode ON, karena markup
ayat-level mewarnai per-huruf/per-rentang, bukan per-kata. Lihat §8.1.

---

## 7. Spesifikasi parser

### 7.1 Algoritma

Markup datar (tidak bersarang), jadi cukup satu pass:

1. Regex global untuk menemukan tag secara berurutan:
   `<(rule|tajweed)\s+class=["']?([a-z_]+)["']?>(.*?)</\1>`. Alternasi
   `(rule|tajweed)` sengaja dibiarkan sebagai jaring pengaman; data asli hanya
   memakai `rule` (§3.2).
2. Scan dari awal string: teks di antara dua match → token tanpa rule.
3. Untuk tiap match: petakan `class` ke `TajweedRule`; kelas tak dikenal →
   token tanpa rule (tinta biasa); isi kosong → lewati.
4. Sisa teks setelah match terakhir → token tanpa rule.

### 7.2 Edge case yang wajib ditangani

| Kasus | Perilaku |
|---|---|
| Kelas tak dikenal | Render `ink` (bukan throw), catat di log agar terdeteksi |
| Tag tak tertutup / markup rusak | Parser melempar `TajweedParseException` → widget fallback ke `fallbackText` |
| `class` dengan/tanpa kutip | Regex toleran keduanya (data asli tanpa kutip) |
| Nilai `class` kosong | Perlakukan sebagai teks biasa |
| Karakter BOM / zero-width (U+FEFF, U+200B) | Di-strip di awal parser |
| Entitas HTML (`&gt;`, `&lt;`, `&amp;`) | Terverifikasi 1 ayat (32:3) memuat `&gt;`; decode sebelum render (atau minimal `&gt;`→`>`), jangan tampilkan literal `&gt;` |
| Ayat tanpa markup (≈1%) | Satu token tanpa rule, render normal |

### 7.3 Sketsa parser

```dart
class TajweedParseException implements Exception {
  final String message;
  const TajweedParseException(this.message);
}

class TajweedParser {
  static final RegExp _tag = RegExp(
    r'<(rule|tajweed)\s+class=["\']?([a-z_]+)["\']?>(.*?)</\1>',
    caseSensitive: false,
  );

  static List<TajweedToken> parse(String source) {
    final clean = source
        .replaceAll(RegExp(r'[\uFEFF\u200B]'), '')
        .replaceAll('&gt;', '>')
        .replaceAll('&lt;', '<')
        .replaceAll('&amp;', '&');
    final tokens = <TajweedToken>[];
    var cursor = 0;

    for (final m in _tag.allMatches(clean)) {
      if (m.start < cursor) throw const TajweedParseException('markup bersarang');
      if (m.start > cursor) {
        tokens.add(TajweedToken(clean.substring(cursor, m.start), null));
      }
      final cls = m.group(2)!;
      final body = m.group(3) ?? '';
      if (body.isNotEmpty) {
        tokens.add(TajweedToken(body, _ruleFor(cls)));
      }
      cursor = m.end;
    }

    if (cursor < clean.length) {
      tokens.add(TajweedToken(clean.substring(cursor), null));
    }
    return tokens;
  }

  static TajweedRule? _ruleFor(String cls) {
    switch (cls) {
      case 'ham_wasl':
      case 'slnt':
      case 'laam_shamsiyah':
        return TajweedRule.silent;
      case 'idgham_wo_ghunnah':
      case 'idgham_mutajanisayn':
      case 'idgham_mutaqaribayn':
        return TajweedRule.idghamBilaghunnah;
      case 'idgham_ghunnah':
      case 'idgham_shafawi':
        return TajweedRule.idghamBighunnah;
      case 'ghunnah':
        return TajweedRule.ghunnah;
      case 'madda_necessary':
        return TajweedRule.maddLazim;
      case 'iqlab':
        return TajweedRule.iqlab;
      case 'madda_obligatory':
      case 'madda_obligatory_mottasel':
        return TajweedRule.maddWajib;
      case 'ikhafa':
      case 'ikhafa_shafawi':
        return TajweedRule.ikhfa;
      case 'madda_normal':
      case 'madda_permissible':
      case 'madda_obligatory_monfasel':
        return TajweedRule.madd;
      case 'qalaqah':
        return TajweedRule.qalqalah;
      default:
        return null;
    }
  }
}
```

---

## 8. Integrasi reader

### 8.1 Verse mode (`QfVerseCard`)

Saat ini `QfVerseCard._buildArabicContent` punya dua jalur:

1. `words` tidak kosong → render per-kata via `QfFlowingWord` (untuk sinkron
   audio karaoke).
2. `words` kosong → `Text(arabicText)`.

Dengan tajwid, tambah **jalur ketiga** yang menang lebih dulu saat mode ON:

```dart
if (showTajweed && (tajweedText?.isNotEmpty ?? false)) {
  return QfTajweedText(
    tajweedText: tajweedText!,
    fallbackText: widget.arabicText,
    baseStyle: arabicStyle,
    colors: colors,
    tajweedColors: context.tajweedColors,
    enabled: true,
  );
}
```

Konsekuensi yang **harus diterima dan didokumentasikan** untuk MVP ayat-level:

- Saat mode tajwid ON, highlight audio **per-kata** (sapuan `QfFlowingWord`)
  tidak aktif — karena markup ayat mewarnai per-rentang, bukan per-kata.
- Highlight audio diganti **highlight ayat utuh** (latar `accentSoft` pada kartu
  ayat aktif) yang sudah ada, tanpa animasi sapuan kata.
- Saat mode tajwid OFF, perilaku sekarang **tidak berubah sama sekali**
  (jalur `QfFlowingWord` utuh).

Ini trade-off sengaja untuk nol perubahan BE. Jalan keluarnya ada di §10
(word-level tajwid).

### 8.2 Toggle "Mode tajwid"

Opt-in, **lokal per-device** (belum jadi setting akun di BE). Disimpan di
`shared_preferences` (pola yang sama dengan cache ringan reader).

- Lokasi UI: toolbar/app bar reader (ikon atau menu `⋯`), satu toggle
  "Tajwid berwarna".
- Default: OFF.
- State dibaca sekali saat reader dibuka; perubahan langsung re-render tanpa
  perlu fetch ulang (data `textUthmaniTajweed` sudah ada di `Verse`).
- Tidak mengubah `UserSettings` (tidak butuh `PATCH /settings`) untuk MVP.

> Bila kelak ingin sinkron antar-perangkat, tambahkan `showTajweed: bool` ke
> `UserSettings` mengikuti pola `showTranslation`/`showTransliteration` di
> `docs/audio.md` — murni penambahan, bukan prasyarat MVP.

### 8.3 Mushaf mode — ditunda

`MushafWord` (§2.10) hanya membawa `text` (`text_imlaei`) per kata; endpoint
`/quran/pages/{page}` **tidak** mengembalikan tajwid. Karena itu mushaf mode
**tidak** mendapat tajwid di MVP. Jalan keluarnya ada di §10.

### 8.4 Kompatibilitas font — tajwid hanya untuk khat Uthmani

`textUthmaniTajweed` adalah **script Uthmani** (memakai `ٱ` alif waslah U+0671
dan `ۡ` sukun Uthmani U+06E1). Terverifikasi **bebas PUA**, jadi tidak ada
glyph yang hilang secara teknis — tetapi *bentuk huruf*-nya tetap Uthmani, bukan
IndoPak.

| Font (`arabicFontFamily`) | Cocok untuk tajwid? | Alasan |
|---|---|---|
| `uthmanic` (KFGQPC Uthmanic Hafs) | ✅ **Terbaik** | Didesain untuk script Uthmani |
| `amiri` (Amiri Quran) | ✅ Bagus | Naskh Uthmani |
| `scheherazade` (Scheherazade New) | ✅ Bagus | Naskh, dukung Uthmani |
| `indopak` (IndoPak Nastaleeq) | ❌ **Tidak** | Script IndoPak ≠ Uthmani; bentuk huruf salah gaya |

Karena `textUthmaniTajweed` adalah varian teks tersendiri, mode tajwid **tidak**
melewati `Verse.textForFont()` (yang memilih `textImlaei`/`textIndopak`).
Saat `showTajweed` menyala, sumber teks dipaksa `textUthmaniTajweed`.

**Aturan UI (sudah diterapkan di `ReaderPreferencesPage`):**

1. Saat tajwid ON, `ArabicFontSelector` **menonaktifkan semua font selain
   `uthmanic`** (Mushaf Madinah), dengan hint "Mode tajwid memakai Khat Mushaf
   Madinah (Uthmani) dan tidak bisa diganti". Font tetap ditampilkan agar
   pengguna tahu pilihannya, hanya tidak bisa dipilih.
2. Saat tajwid dinyalakan, preferensi **otomatis berpindah ke `uthmanic`**
   apa pun font sebelumnya.
3. Saat tajwid OFF, semua opsi font aktif kembali.
4. Ukuran font (`arabicFontSize`) **tetap bisa diubah**; yang dikunci hanya
   jenis font.

**Catatan render:** reader juga memaksa `arabicFontFamily = 'uthmanic'` saat
`showTajweed` true (di `QfVerseReaderShell`), sebagai jaring pengaman bila
preferensi lama tersimpan font lain. Bila kelak BE mengekspos varian tajwid
IndoPak (`text_indopak_nastaleeq` ber-tajwid), aturan ini perlu dilonggarkan.

---

## 9. Aksesibilitas

- Warna **bukan satu-satunya pembawa makna**: harakat teks tetap utuh dan
  terbaca; warna hanya penegas aturan. Pengguna buta warna tetap bisa membaca
  harakat normal.
- Warna `silent` (abu) sengaja redup karena hurufnya tidak dibaca — tapi tetap
  terlihat sebagai "ditandai berbeda" dari huruf normal.
- Kontras tiap warna non-silent ≥ 4.5:1 (lihat §4).
- Tidak ada motion/animasi tambahan di `QfTajweedText` — render statis,
  selaras prinsip motion §6 design system.

---

## 10. Roadmap — word-level tajwid (butuh BE)

Untuk mengembalikan **sinkron pewarnaan per-kata dengan audio** dan mengaktifkan
tajwid di **mushaf mode**, markup tajwid harus turun ke level kata.

### 10.1 Perubahan BE yang diminta

Sumber kata sudah dibaca BE — `build/verses.go` CTE `teks` mengambil
`w.data->>'text_uthmani_tajweed'` per kata untuk merakit teks ayat. Yang kurang
hanya **mengeksposnya per kata di response**:

| Endpoint | Tambahan field |
|---|---|
| `GET /quran/chapters/:chapter/verses` | `words[].textUthmaniTajweed` |
| `GET /quran/juz/:juz/verses` | `words[].textUthmaniTajweed` |
| `GET /quran/schedules/:id/verses` | `words[].textUthmaniTajweed` |
| `GET /quran/pages/{page}` | `lines[].words[].textUthmaniTajweed` |

Untuk jalur verse, perubahannya kecil: tambah satu key `textUthmaniTajweed` ke
`jsonb_build_object` di CTE `arti` (`build/verses.go`). Jalur mushaf (`/pages`)
butuh penambahan kolom terpisah di builder mushaf, karena `MushafWord` dibangun
dari `mushafs:2` + `quran_core` word secara terpisah.

### 10.2 Dampak di Flutter setelah BE siap

- `WordItem` + `WordItemModel` + `MushafWord` + `MushafWordModel` menambah field
  `textUthmaniTajweed`.
- `QfFlowingWord` menerima markup tajwid per kata → setiap kata dirender
  `Text.rich` berwarna, animasi sapuan audio tetap jalan (warna kata aktif
  sementara didominasi sapuan, kata non-aktif menampilkan warna tajwidnya).
- `MushafJustifiedLineRow` menerima markup per kata → mushaf mode ikut berwarna.

Ini **menggantikan** jalur ayat-level §8.1, bukan menambah. Sampai BE siap,
MVP ayat-level sudah memberi nilai penuh (membaca tajwid berwarna di verse mode).

---

## 11. Testing

**Unit (`test/features/quran/domain/utils/tajweed_parser_test.dart`):**

- Parse ayat 1:1 → jumlah token benar, `ham_wasl` → `silent`,
  `madda_normal` → `madd`, dst.
- `idgham_wo_ghunnah`/`idgham_mutajanisayn`/`idgham_mutaqaribayn` →
  `idghamBilaghunnah`; `idgham_ghunnah`/`idgham_shafawi` → `idghamBighunnah`.
- `madda_obligatory_mottasel`/`_monfasel` (kelas aktual) → `maddWajib` untuk
  muttasil, `madd` untuk munfasil.
- `ikhafa*` → `ikhfa`, `iqlab` → `iqlab`, `madda_necessary` → `maddLazim`.
- Teks tanpa tag → satu token tanpa rule.
- Kelas tak dikenal → token `ink` (tidak throw).
- Markup rusak (tag tak tertutup) → `TajweedParseException`.
- Entitas `&gt;` → ter-decode jadi `>` (kasus 32:3).
- `class` dikutip vs tidak → hasil identik.
- BOM/zero-width di-strip.
- Alternasi `<rule>` dan `<tajweed>` sama-sama ter-parse.

**Widget (`test/core/widgets/qf_tajweed_text_test.dart`):**

- `enabled: false` → render teks polos, tidak ada span berwarna.
- `enabled: true` → rentang `madda`/`ghunnah`/`qalqalah` punya warna sesuai token.
- Token madd yang isinya cuma tanda (`ـٰ`) menyerap huruf dasarnya, jadi satu
  huruf diwarnai utuh (bukan cuma tandanya).
- `tajweedText` kosong → fallback ke `fallbackText`.

**Widget (`test/features/settings/.../arabic_font_selector_test.dart`):**

- `disabledFontKeys: {'indopak'}` → tap IndoPak **tidak** memicu `onFontSelected`;
  tap font Uthmani lain memicu.

**Regresi:**

- `QfVerseCard` mode tajwid OFF → jalur `QfFlowingWord` tidak berubah (test
  audio highlight lama tetap hijau).

---

## 12. Risiko

| Risiko | Tingkat | Mitigasi |
|---|---|---|
| QF kelak mengubah `<rule>` → `<tajweed>` | Rendah | Parser toleran keduanya (alternasi regex) |
| Kelas baru muncul dari sync QF berikutnya | Rendah | Kelas tak dikenal di-log, tidak crash; §3.4 dijalankan ulang saat sync besar |
| Tajwid ON menonaktifkan sapuan audio per-kata | Diterima (trade-off) | Didokumentasikan §8.1; dipulihkan di §10 |
| Warna tajwid rendah kontras di tema tertentu | Sedang | Uji kontras §4 sebelum rilis |
| Regresi reader per-ayat | Rendah | Jalur default tidak diubah; test regresi |

---

## 13. Definition of Done (MVP)

- [ ] `TajweedColors` terdaftar di `ThemeData.extensions` (light + dark).
- [ ] `TajweedParser` lulus unit test §11.
- [ ] `QfTajweedText` merender ayat 1:1 dengan warna tajwid yang benar.
- [ ] Toggle "Tajwid berwarna" di reader, default OFF, tersimpan lokal.
- [ ] Mode tajwid OFF tidak mengubah perilaku reader yang ada (regresi hijau).
- [ ] Saat tajwid ON, opsi IndoPak nonaktif + hint; font otomatis pindah ke
      `uthmanic` bila sebelumnya `indopak` (§8.4).
- [ ] Mushaf mode dan sapuan audio per-kata di-dokumentasikan sebagai trade-off
      MVP (bukan bug).
- [ ] Verifikasi §3.4 sudah dilakukan dan tabel §3.3 diselaraskan.

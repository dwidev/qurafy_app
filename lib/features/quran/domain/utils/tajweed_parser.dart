/// Satu potong teks hasil parsing markup tajwid.
class TajweedToken {
  final String text;
  final TajweedRule? rule;

  const TajweedToken(this.text, this.rule);
}

/// Kelompok aturan tajwid yang masing-masing punya warna.
///
/// Pengelompokan mengikuti palet "kode warna mushaf": beberapa aturan boleh
/// berbagi satu warna.
/// - [idghamBilaghunnah] (merah): idgham tanpa ghunnah + mutajanisain/mutaqaribain.
/// - [idghamBighunnah] (pink): idgham bighunnah + idgham mimi (syafawi).
/// - [ghunnah] (pink): ghunnah.
/// - [maddLazim] (pink): mad lazim / farq.
/// - [iqlab] (biru): iqlab.
/// - [maddWajib] (biru): mad wajib muttasil.
/// - [ikhfa] (hijau): ikhfa haqiqi + syafawi.
/// - [madd] (hijau): mad thabi'i, mad jaiz (munfasil/'arid), mad silah.
/// - [qalqalah] (ungu): qalqalah.
///
/// Satu kelompok menaungi beberapa kelas markup (lihat [TajweedParser]).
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

/// Markup tajwid tidak sesuai bentuk yang diharapkan.
class TajweedParseException implements Exception {
  final String message;

  const TajweedParseException(this.message);

  @override
  String toString() => 'TajweedParseException: $message';
}

/// Parser untuk `textUthmaniTajweed`, bentuk `<rule class=...>teks</rule>`.
///
/// Data asli memakai tag `<rule>` (bukan `<tajweed>`), `class` tanpa tanda
/// kutip, dan markup datar kecuali satu pengecualian: `custom-alef-maksora`
/// bersarang di dalam `madda_normal`. Parser tetap menerima `<tajweed>` sebagai
/// jaring pengaman. Lihat docs/quran-tajweed-reader.md §3.
///
/// Hasilnya murni teks + kelompok aturan, tanpa Flutter, sehingga bisa
/// di-cache dan di-unit-test terpisah dari widget.
class TajweedParser {
  const TajweedParser._();

  static final RegExp _tag = RegExp(
    r'''<(rule|tajweed)\s+class=["']?([a-z_]+)["']?>(.*?)</\1>''',
    caseSensitive: false,
    dotAll: true,
  );

  static final RegExp _invisible = RegExp(r'[\uFEFF\u200B]');

  /// Pembungkus `custom-alef-maksora` — hanya petunjuk bentuk huruf, bukan
  /// aturan tajwid. Dibuang agar `madda_normal` yang menaunginya menjadi tag
  /// datar dengan isi langsung `ٰ`.
  static final RegExp _alefMaksora = RegExp(
    "<rule\\s+class=[\"']?custom-alef-maksora[\"']?>(.*?)</rule>",
    caseSensitive: false,
    dotAll: true,
  );

  /// Mengubah [source] menjadi daftar token berurutan.
  ///
  /// Teks di luar tag menjadi token tanpa [TajweedToken.rule] (tinta biasa).
  /// Melempar [TajweedParseException] bila markup rusak — pemanggil diharapkan
  /// jatuh ke teks bersih, bukan menampilkan tag mentah.
  static List<TajweedToken> parse(String source) {
    final clean = source
        .replaceAllMapped(_alefMaksora, (m) => m.group(1) ?? '')
        .replaceAll(_invisible, '');
    final tokens = <TajweedToken>[];
    var cursor = 0;

    for (final match in _tag.allMatches(clean)) {
      if (match.start < cursor) {
        throw const TajweedParseException('tag tajwid bertumpuk');
      }
      if (match.start > cursor) {
        _addPlain(tokens, clean.substring(cursor, match.start));
      }
      final body = match.group(3) ?? '';
      if (body.isNotEmpty) {
        tokens.add(
          TajweedToken(_decodeEntities(body), _ruleFor(match.group(2)!)),
        );
      }
      cursor = match.end;
    }

    if (cursor < clean.length) {
      _addPlain(tokens, clean.substring(cursor));
    }
    return tokens;
  }

  /// Menambah potongan teks biasa; `<` yang tersisa berarti tag tidak tertutup.
  static void _addPlain(List<TajweedToken> out, String raw) {
    if (raw.contains('<')) {
      throw const TajweedParseException('markup tajwid tidak lengkap');
    }
    final text = _decodeEntities(raw);
    if (text.isNotEmpty) out.add(TajweedToken(text, null));
  }

  static String _decodeEntities(String text) {
    if (!text.contains('&')) return text;
    return text
        .replaceAll('&gt;', '>')
        .replaceAll('&lt;', '<')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');
  }

  static TajweedRule? _ruleFor(String className) {
    switch (className) {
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

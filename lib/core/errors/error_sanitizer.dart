/// Membersihkan teks sebelum dikirim ke Crashlytics.
///
/// Yang dibuang hanya rahasia dan data pribadi; sisa pesan aslinya
/// dipertahankan supaya laporan masih bisa ditelusuri. Dipakai untuk pesan
/// HTTP, exception, dan stack trace, karena body respons API bisa memuat
/// keduanya.
String sanitizeForCrashlytics(String text) {
  var result = text;

  // Header autentikasi dan cookie, dengan atau tanpa skema Bearer.
  result = result.replaceAllMapped(
    RegExp(
      r'(authorization|cookie|set-cookie)\s*:\s*[^\r\n]+',
      caseSensitive: false,
    ),
    (match) => '${match[1]}: [redacted]',
  );
  result = result.replaceAllMapped(
    RegExp(r'\b(bearer|basic)\s+[A-Za-z0-9\-._~+/=]+', caseSensitive: false),
    (match) => '${match[1]} [redacted]',
  );

  // Nilai token/kata sandi di body JSON atau query string.
  result = result.replaceAllMapped(
    RegExp(
      r'''(["']?(?:access[_-]?token|refresh[_-]?token|id[_-]?token|token|password|passcode|secret|api[_-]?key)["']?\s*[:=]\s*)("[^"]*"|'[^']*'|[^\s,&}\]]+)''',
      caseSensitive: false,
    ),
    (match) => '${match[1]}[redacted]',
  );

  // Email dan nomor telepon.
  result = result.replaceAll(
    RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
    '[email]',
  );

  // Nomor ponsel Indonesia dan internasional. Nomor telepon rumah dan deretan
  // angka lain (tanggal, id) sengaja tidak disentuh agar laporan tetap terbaca.
  result = result.replaceAll(RegExp(r'(?:\+62|62|0)8\d{7,11}'), '[phone]');
  result = result.replaceAll(RegExp(r'\+\d{9,15}'), '[phone]');

  return result;
}

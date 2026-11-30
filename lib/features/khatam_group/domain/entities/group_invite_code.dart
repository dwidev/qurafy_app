/// Utilitas kode undangan grup Khatam (`docs/api-contract.md` §3.20.7).
///
/// Kode undangan: **6 karakter base32 tanpa `I/O/0/1`** (mis. `A2B3C4`).
library;

/// Alfabet kode undangan — base32 tanpa huruf/angka yang mudah tertukar
/// (`I`/`O`/`0`/`1`), agar mudah dibaca & diketik.
const String kInviteCodeAlphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';

/// Panjang kode undangan.
const int kInviteCodeLength = 6;

/// Ambil kode undangan dari teks bebas (isi QR, tempelan, dll.), atau `null`
/// bila tak ada.
///
/// Tiga bentuk yang diterima — sengaja **ketat**, bukan sekadar "ada 6 karakter
/// berurutan di suatu tempat", supaya QR acak / teks biasa tak salah dibaca
/// sebagai kode:
///
/// 1. **Kode telanjang** — seluruh teks (setelah dipangkas spasi) persis
///    [kInviteCodeLength] karakter dari [kInviteCodeAlphabet], mis. `A2B3C4`.
///    Ini isi QR yang dihasilkan aplikasi (mobile meng-QR-kan kode mentah).
/// 2. **Sematkan di URL/deep-link** — ada parameter `code=<6 karakter>`
///    (mis. `https://qurafy.site/join?code=A2B3C4`). Bila param `code` ada tapi
///    isinya bukan kode sah, hasilnya `null` (jangan cari di tempat lain).
/// 3. **Kode di path URL** — segmen terakhir bertanda `/join/<6 karakter>`,
///    cocok dengan `inviteLink` server (`https://qurafy.site/join/A2B3C4`).
///
/// Huruf besar/kecil dianggap sama.
String? extractInviteCode(String? raw) {
  if (raw == null) return null;
  final text = raw.trim();
  if (text.isEmpty) return null;

  // 1. Kode telanjang: seluruh string adalah kode.
  final whole = text.toUpperCase();
  if (_isInviteCode(whole)) return whole;

  // 2. `code=<kode>` di dalam URL / query string. Ambil nilai param `code`
  //    secara eksplisit; jangan menebak dari potongan teks lain.
  final paramMatch = RegExp(
    r'(?:^|[?&/\s])code=([A-Za-z0-9]+)',
    caseSensitive: false,
  ).firstMatch(text);
  if (paramMatch != null) {
    final candidate = paramMatch.group(1)!.toUpperCase();
    return _isInviteCode(candidate) ? candidate : null;
  }

  // 3. Kode di path URL: `.../join/<kode>` (bentuk `inviteLink` server).
  final pathMatch = RegExp(
    r'/join/([A-Za-z0-9]+)',
    caseSensitive: false,
  ).firstMatch(text);
  if (pathMatch != null) {
    final candidate = pathMatch.group(1)!.toUpperCase();
    return _isInviteCode(candidate) ? candidate : null;
  }

  return null;
}

/// `true` bila [candidate] persis kode undangan yang sah.
bool _isInviteCode(String candidate) {
  if (candidate.length != kInviteCodeLength) return false;
  for (var i = 0; i < candidate.length; i++) {
    if (!kInviteCodeAlphabet.contains(candidate[i])) return false;
  }
  return true;
}

/// Saring input mentah menjadi karakter kode yang sah (hanya alfabet, dipaksa
/// huruf besar), tanpa memotong berdasarkan posisi. Dipakai kotak OTP manual
/// agar tempelan & ketikan salah tetap dibersihkan.
String sanitizeInviteCodeInput(String raw) {
  final buffer = StringBuffer();
  for (final ch in raw.toUpperCase().split('')) {
    if (kInviteCodeAlphabet.contains(ch)) buffer.write(ch);
  }
  return buffer.toString();
}

/// Deteksi "grup sudah tak ada / pemanggil bukan anggota lagi" dari kode galat
/// server (`docs/api-contract.md` §3.20.18).
///
/// Dipakai saat memuat ulang grup: host menghapus grup, atau pemanggil
/// dikeluarkan — server membalas `404`/`403`. UI harus **keluar dari ruang
/// tunggu/detail** dan kembali ke keadaan "belum punya grup", bukan tetap
/// menampilkan layar lama.
library;

/// Kode galat yang berarti grup tak lagi bisa diakses pemanggil.
///
/// - `GROUP_NOT_FOUND` (404) — grup tak ada (dihapus host).
/// - `GROUP_NOT_MEMBER` (403) — pemanggil bukan anggota lagi.
/// - `NOT_GROUP_PARTICIPANT` (403) — grup tak ada di riwayat pemanggil.
const Set<String> kGroupGoneCodes = {
  'GROUP_NOT_FOUND',
  'GROUP_NOT_MEMBER',
  'NOT_GROUP_PARTICIPANT',
};

/// `true` bila [code] menandakan grup sudah tak ada / tak bisa diakses lagi.
bool isGroupGoneCode(String? code) =>
    code != null && kGroupGoneCodes.contains(code);

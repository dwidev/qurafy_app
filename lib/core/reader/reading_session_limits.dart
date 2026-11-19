/// Ambang durasi sesi baca yang diterima backend
/// (`docs/api-contract.md` §3.10, §3.12, sesi grup): sesi di bawah satu menit
/// ditolak, bukan dibulatkan.
const int minReadingSessionSeconds = 60;

/// Pesan yang ditampilkan saat durasi sesi di bawah ambang.
const String minReadingSessionMessage =
    'Sesi baca minimal 1 menit untuk disimpan.';

/// Terjemahan kode error backend (`docs/api-contract.md`) menjadi kalimat
/// Indonesia yang bisa langsung ditampilkan ke pengguna.
///
/// Kode yang tidak dikenal jatuh ke pesan per status HTTP, lalu ke pesan umum —
/// pesan mentah server (biasanya Inggris) tidak pernah ditampilkan.
library;

const Map<String, String> _byCode = {
  // Auth
  'INVALID_TOKEN': 'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  'TOKEN_EXPIRED': 'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  'UNAUTHORIZED': 'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  'REFRESH_TOKEN_INVALID':
      'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',

  // Umum
  'INVALID_REQUEST': 'Data yang dikirim belum sesuai. Periksa lalu coba lagi.',
  'INVALID_DATE_RANGE': 'Rentang tanggalnya belum benar. Periksa lagi.',
  'CALENDAR_RANGE_TOO_WIDE':
      'Rentang tanggal terlalu panjang. Pilih rentang yang lebih pendek.',
  'TOO_MANY_REQUESTS':
      'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
  'INTERNAL_ERROR': 'Server sedang bermasalah. Coba lagi nanti.',
  'INTERNAL_SERVER_ERROR': 'Server sedang bermasalah. Coba lagi nanti.',

  // Khatam plan
  'KHATAM_PLAN_ALREADY_ACTIVE':
      'Kamu masih punya rencana khatam yang aktif. Selesaikan atau batalkan '
      'dulu sebelum membuat yang baru.',
  'KHATAM_PLAN_NOT_ACTIVE':
      'Rencana khatam ini sedang tidak aktif. Muat ulang halamannya.',
  'KHATAM_PLAN_NOT_FOUND': 'Rencana khatam tidak ditemukan.',
  'KHATAM_SCHEDULE_NOT_FOUND':
      'Jadwal bacaan ini tidak ditemukan. Muat ulang halamannya.',
  'KHATAM_ARCHIVE_NOT_FOUND': 'Arsip khatam tidak ditemukan.',
  'OUT_OF_BOUNDS_VERSE': 'Ayat ini di luar jangkauan porsi hari ini.',
  'PAUSE_COUNT_EXCEEDED':
      'Kuota jeda rencana ini sudah terpakai penuh. Jeda bacaanmu tetap aman — '
      'setelah jeda ini selesai, rencana lanjut seperti biasa.',
  'PAUSE_DURATION_EXCEEDED':
      'Satu kali jeda paketmu sudah mencapai batas maksimalnya. Pilih tanggal '
      'yang lebih dekat, atau lanjut jeda setelah ini.',
  'PAUSE_QUOTA_EXCEEDED':
      'Kuota jeda paketmu sudah habis. Bacaanmu tetap aman.',
  'PAUSE_TOTAL_SHIFT_EXCEEDED':
      'Tanggal target rencana ini sudah bergeser sejauh yang bisa ditampung '
      'paketmu. Kamu bisa menyesuaikan jadwal lewat Smart Recovery.',
  'PAUSE_END_DATE_REQUIRED': 'Pilih tanggal selesainya jeda dulu.',
  'PAUSE_REASON_INVALID': 'Alasan jeda belum sesuai. Pilih salah satu opsi.',
  'PAUSE_REASON_NOTE_TOO_LONG': 'Catatan jeda terlalu panjang.',
  'PLAN_NOT_PAUSED': 'Rencana ini sedang tidak dijeda. Muat ulang halamannya.',

  // Entitlement / langganan
  'ANALYTICS_PRO_REQUIRED': 'Fitur ini tersedia di paket Pro.',
  'ARCHIVE_EXPORT_PRO_REQUIRED': 'Ekspor arsip tersedia di paket Pro.',
  'ARCHIVE_SHARE_PRO_REQUIRED': 'Berbagi arsip tersedia di paket Pro.',
  'WEEKLY_RECAP_PRO_REQUIRED': 'Rekap mingguan tersedia di paket Pro.',
  'GROUP_KHATAM_HOST_PRO_REQUIRED':
      'Menjadi host Khatam Bareng tersedia di paket Pro.',
  'REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED':
      'Jam pengingat pilihan sendiri tersedia di paket Pro.',
  'MUSHAF_THEME_PRO_REQUIRED': 'Tema mushaf ini tersedia di paket Pro.',

  // Khatam Bareng / grup
  'GROUP_NOT_FOUND': 'Grup tidak ditemukan.',
  'GROUP_NOT_MEMBER': 'Kamu bukan anggota grup ini.',
  'NOT_GROUP_PARTICIPANT': 'Kamu bukan peserta grup ini.',
  'ALREADY_IN_ACTIVE_GROUP': 'Kamu sudah bergabung di grup khatam yang lain.',
  'GROUP_FULL': 'Grup ini sudah penuh.',
  'GROUP_EMPTY': 'Grup belum punya anggota yang bisa mulai.',
  'GROUP_ALREADY_STARTED': 'Grup ini sudah dimulai.',
  'GROUP_NOT_STARTED': 'Grup ini belum dimulai.',
  'GROUP_START_LOCKED':
      'Grup belum bisa dimulai. Masih ada anggota yang belum menerima '
      'undangan.',
  'GROUP_START_DATE_INVALID': 'Tanggal mulai grup belum valid.',
  'GROUP_TARGET_DATE_INVALID': 'Tanggal target grup belum valid.',
  'GROUP_TIMEZONE_INVALID': 'Zona waktu grup belum valid.',
  'GROUP_MODE_UNSUPPORTED': 'Mode grup ini belum didukung.',
  'GROUP_NAME_REQUIRED': 'Nama grup wajib diisi.',
  'GROUP_MEMBER_LIMIT_EXCEEDED': 'Jumlah anggota sudah mencapai batas paketmu.',
  'GROUP_HOST_LIMIT_EXCEEDED':
      'Kamu sudah menjadi host di grup sebanyak batas paketmu.',
  'GROUP_MAX_SESSIONS_EXCEEDED':
      'Jumlah sesi baca grup sudah mencapai batas paketmu.',
  'GROUP_HOST_ONLY': 'Hanya host yang bisa melakukan ini.',
  'GROUP_MEMBERS_PENDING': 'Masih ada anggota yang belum menerima undangan.',
  'GROUP_NOT_ARCHIVED': 'Grup ini belum diarsipkan.',
  'GROUP_INVITATION_INVALID': 'Undangan grup ini tidak valid.',
  'GROUP_INVITATION_EXPIRED': 'Undangan grup ini sudah kedaluwarsa.',
  'INVITATION_NOT_FOUND': 'Undangan tidak ditemukan.',
  'INVITE_CODE_NOT_FOUND': 'Kode undangan tidak ditemukan.',
  'INVITE_CLOSED': 'Undangan grup ini sudah ditutup.',
  'INVITE_ALREADY_CLOSED': 'Undangan grup ini sudah ditutup.',
  'INVITE_WINDOW_EXPIRED': 'Masa bergabung grup ini sudah lewat.',
  'RELAY_SLOT_NOT_FOUND': 'Porsi ini tidak ditemukan.',
  'RELAY_SLOT_NOT_OPEN': 'Porsi ini tidak sedang terbuka.',
  'RELAY_SLOT_ALREADY_TAKEN': 'Porsi ini baru saja diambil orang lain.',
  'RELAY_SLOT_ALREADY_DONE': 'Porsi ini sudah selesai dibaca.',
  'RELAY_SLOT_RANGE_UNAVAILABLE': 'Rentang porsi ini sudah tidak tersedia.',
  'NOT_YOUR_SLOT': 'Porsi ini bukan milikmu.',

  // Habit
  'HABIT_NOT_FOUND': 'Kebiasaan tidak ditemukan.',
  'HABIT_DUPLICATE': 'Kebiasaan dengan nama ini sudah ada.',
  'HABIT_DERIVED_READ_ONLY':
      'Kebiasaan ini otomatis dari aktivitas bacaan, jadi tidak bisa diubah.',

  // Notifikasi & pengingat
  'NOTIFICATION_NOT_FOUND': 'Notifikasi tidak ditemukan.',
  'NOTIFICATION_CATEGORY_INVALID': 'Kategori notifikasi belum valid.',
  'NOTIFICATION_SEND_HOUR_INVALID': 'Jam pengingat belum valid.',
  'NOTIFICATION_SEND_HOUR_CONFLICTS_QUIET_HOURS':
      'Jam pengingat bentrok dengan jam tenang.',
  'REMINDER_KIND_INVALID': 'Jenis pengingat belum valid.',
  'REMINDER_TIMEZONE_INVALID': 'Zona waktu pengingat belum valid.',
  'REMINDER_SEND_HOUR_INVALID': 'Jam pengingat belum valid.',
  'REMINDER_BEHIND_HOUR_INVALID': 'Jam pengingat belum valid.',
  'REMINDER_QUIET_HOURS_INVALID': 'Jam tenang belum valid.',
  'REMINDER_QUIET_HOURS_TOO_LONG': 'Rentang jam tenang terlalu panjang.',
  'REMINDER_SEND_HOUR_CONFLICTS_QUIET_HOURS':
      'Jam pengingat bentrok dengan jam tenang.',
  'REMINDER_DAILY_LIMIT_EXCEEDED':
      'Jumlah pengingat harian sudah mencapai batas paketmu.',
  'REMINDER_DEVICE_LIMIT_EXCEEDED':
      'Jumlah perangkat untuk pengingat sudah mencapai batas paketmu.',
  'REMINDER_PLAN_REQUIRED': 'Buat rencana khatam dulu untuk memakai pengingat.',
  'REMINDER_TIER_REQUIRED': 'Fitur pengingat ini tersedia di paket tertentu.',

  // Quran
  'MUSHAF_PAGE_NOT_FOUND': 'Halaman mushaf tidak ditemukan.',
  'TAFSIR_NOT_FOUND': 'Tafsir untuk ayat ini tidak tersedia.',
  'TAFSIR_SOURCE_INVALID': 'Sumber tafsir belum valid.',
  'AUDIO_TRACK_NOT_FOUND': 'Audio tidak ditemukan.',
  'AYAH_AUDIO_NOT_AVAILABLE': 'Audio ayat ini belum tersedia.',
  'RECITER_NOT_FOUND': 'Qari tidak ditemukan.',
  'SAVED_VERSE_NOT_FOUND': 'Ayat simpanan tidak ditemukan.',

  // Pembelian
  'PURCHASE_RECEIPT_INVALID': 'Bukti pembelian tidak valid.',
  'PURCHASE_PRODUCT_UNKNOWN': 'Paket ini tidak dikenal.',
  'PURCHASE_PROVIDER_UNAVAILABLE':
      'Toko aplikasi sedang tidak bisa dihubungi. Coba lagi nanti.',
  'SUBSCRIPTION_GRANT_INVALID': 'Aktivasi langganan tidak valid.',
  'SIGNATURE_INVALID': 'Permintaan tidak valid.',
};

const Map<int, String> _byStatus = {
  400: 'Permintaan belum bisa diproses. Periksa data lalu coba lagi.',
  401: 'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  403: 'Kamu tidak punya akses untuk tindakan ini.',
  404: 'Data yang dicari tidak ditemukan.',
  408: 'Server terlalu lama merespons. Coba lagi.',
  409: 'Data sudah berubah. Muat ulang halaman lalu coba lagi.',
  413: 'Data yang dikirim terlalu besar.',
  422: 'Data yang dikirim belum sesuai. Periksa lalu coba lagi.',
  429: 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
  500: 'Server sedang bermasalah. Coba lagi nanti.',
  502: 'Server sedang bermasalah. Coba lagi nanti.',
  503: 'Layanan sedang tidak tersedia. Coba lagi nanti.',
  504: 'Server terlalu lama merespons. Coba lagi.',
};

/// Pesan siap tampil untuk error backend: utamakan [code], lalu [statusCode].
String apiErrorMessage({String? code, int? statusCode}) {
  final mapped = code == null ? null : _byCode[code];
  if (mapped != null) return mapped;
  final byStatus = statusCode == null ? null : _byStatus[statusCode];
  if (byStatus != null) return byStatus;
  if (statusCode != null && statusCode >= 500) {
    return 'Server sedang bermasalah. Coba lagi nanti.';
  }
  return 'Terjadi kesalahan. Coba lagi.';
}

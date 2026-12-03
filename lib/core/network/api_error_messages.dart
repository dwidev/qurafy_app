/// Terjemahan kode error backend (`docs/api-contract.md`) menjadi kalimat yang
/// bisa langsung ditampilkan ke pengguna.
///
/// Kode yang tidak dikenal jatuh ke pesan per status HTTP, lalu ke pesan umum —
/// pesan mentah server tidak pernah ditampilkan. Bahasa default English; pemanggil
/// yang punya akses ke bahasa aktif (mis. dari header `Accept-Language`) bisa
/// meminta versi Indonesia.
library;

import '../localization/app_language.dart';

const Map<String, (String, String)> _byCode = {
  // Auth
  'INVALID_TOKEN': (
    'Your session has ended. Sign in again to continue.',
    'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  ),
  'TOKEN_EXPIRED': (
    'Your session has ended. Sign in again to continue.',
    'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  ),
  'UNAUTHORIZED': (
    'Your session has ended. Sign in again to continue.',
    'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  ),
  'REFRESH_TOKEN_INVALID': (
    'Your session has ended. Sign in again to continue.',
    'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  ),

  // Umum
  'INVALID_REQUEST': (
    'Something in the request is off. Check it and try again.',
    'Data yang dikirim belum sesuai. Periksa lalu coba lagi.',
  ),
  'INVALID_DATE_RANGE': (
    "That date range isn't right. Check it again.",
    'Rentang tanggalnya belum benar. Periksa lagi.',
  ),
  'CALENDAR_RANGE_TOO_WIDE': (
    'That date range is too long. Pick a shorter one.',
    'Rentang tanggal terlalu panjang. Pilih rentang yang lebih pendek.',
  ),
  'TOO_MANY_REQUESTS': (
    'Too many requests. Wait a moment and try again.',
    'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
  ),
  'INTERNAL_ERROR': (
    'The server is having trouble. Try again later.',
    'Server sedang bermasalah. Coba lagi nanti.',
  ),
  'INTERNAL_SERVER_ERROR': (
    'The server is having trouble. Try again later.',
    'Server sedang bermasalah. Coba lagi nanti.',
  ),

  // Khatam plan
  'KHATAM_PLAN_ALREADY_ACTIVE': (
    'You still have an active khatam plan. Finish or cancel it before starting a new one.',
    'Kamu masih punya rencana khatam yang aktif. Selesaikan atau batalkan '
        'dulu sebelum membuat yang baru.',
  ),
  'KHATAM_PLAN_NOT_ACTIVE': (
    'This khatam plan is not active. Reload the page.',
    'Rencana khatam ini sedang tidak aktif. Muat ulang halamannya.',
  ),
  'KHATAM_PLAN_NOT_FOUND': (
    'Khatam plan not found.',
    'Rencana khatam tidak ditemukan.',
  ),
  'KHATAM_SCHEDULE_NOT_FOUND': (
    'This reading schedule was not found. Reload the page.',
    'Jadwal bacaan ini tidak ditemukan. Muat ulang halamannya.',
  ),
  'KHATAM_ARCHIVE_NOT_FOUND': (
    'Khatam archive not found.',
    'Arsip khatam tidak ditemukan.',
  ),
  'OUT_OF_BOUNDS_VERSE': (
    "This ayah is outside today's portion.",
    'Ayat ini di luar jangkauan porsi hari ini.',
  ),
  'PAUSE_COUNT_EXCEEDED': (
    "You've used all the pauses for this plan. Your reading is still safe — once this pause ends, the plan picks up as usual.",
    'Kuota jeda rencana ini sudah terpakai penuh. Jeda bacaanmu tetap aman — '
        'setelah jeda ini selesai, rencana lanjut seperti biasa.',
  ),
  'PAUSE_DURATION_EXCEEDED': (
    "This pause has reached the longest your plan allows. Pick a closer date, or pause again after this one.",
    'Satu kali jeda paketmu sudah mencapai batas maksimalnya. Pilih tanggal '
        'yang lebih dekat, atau lanjut jeda setelah ini.',
  ),
  'PAUSE_QUOTA_EXCEEDED': (
    "You've used all the pauses your plan allows. Your reading is still safe.",
    'Kuota jeda paketmu sudah habis. Bacaanmu tetap aman.',
  ),
  'PAUSE_TOTAL_SHIFT_EXCEEDED': (
    "This plan's target date has moved as far as your plan allows. You can adjust the schedule with Smart Recovery.",
    'Tanggal target rencana ini sudah bergeser sejauh yang bisa ditampung '
        'paketmu. Kamu bisa menyesuaikan jadwal lewat Smart Recovery.',
  ),
  'PAUSE_END_DATE_REQUIRED': (
    'Choose the pause end date first.',
    'Pilih tanggal selesainya jeda dulu.',
  ),
  'PAUSE_REASON_INVALID': (
    "That pause reason isn't valid. Pick one of the options.",
    'Alasan jeda belum sesuai. Pilih salah satu opsi.',
  ),
  'PAUSE_REASON_NOTE_TOO_LONG': (
    'The pause note is too long.',
    'Catatan jeda terlalu panjang.',
  ),
  'PLAN_NOT_PAUSED': (
    'This plan is not paused. Reload the page.',
    'Rencana ini sedang tidak dijeda. Muat ulang halamannya.',
  ),

  // Entitlement / langganan
  'ANALYTICS_PRO_REQUIRED': (
    'This feature is available with Pro.',
    'Fitur ini tersedia di paket Pro.',
  ),
  'ARCHIVE_EXPORT_PRO_REQUIRED': (
    'Archive export is available with Pro.',
    'Ekspor arsip tersedia di paket Pro.',
  ),
  'ARCHIVE_SHARE_PRO_REQUIRED': (
    'Archive sharing is available with Pro.',
    'Berbagi arsip tersedia di paket Pro.',
  ),
  'WEEKLY_RECAP_PRO_REQUIRED': (
    'The weekly recap is available with Pro.',
    'Rekap mingguan tersedia di paket Pro.',
  ),
  'GROUP_KHATAM_HOST_PRO_REQUIRED': (
    'Hosting Group Khatam is available with Pro.',
    'Menjadi host Khatam Bareng tersedia di paket Pro.',
  ),
  'REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED': (
    'Choosing your own reminder time is available with Pro.',
    'Jam pengingat pilihan sendiri tersedia di paket Pro.',
  ),
  'MUSHAF_THEME_PRO_REQUIRED': (
    'This mushaf theme is available with Pro.',
    'Tema mushaf ini tersedia di paket Pro.',
  ),

  // Khatam Bareng / grup
  'GROUP_NOT_FOUND': ('Group not found.', 'Grup tidak ditemukan.'),
  'GROUP_NOT_MEMBER': (
    "You're not a member of this group.",
    'Kamu bukan anggota grup ini.',
  ),
  'NOT_GROUP_PARTICIPANT': (
    "You're not a participant in this group.",
    'Kamu bukan peserta grup ini.',
  ),
  'ALREADY_IN_ACTIVE_GROUP': (
    "You've already joined another khatam group.",
    'Kamu sudah bergabung di grup khatam yang lain.',
  ),
  'GROUP_FULL': ('This group is full.', 'Grup ini sudah penuh.'),
  'GROUP_EMPTY': (
    'The group has no members who can start yet.',
    'Grup belum punya anggota yang bisa mulai.',
  ),
  'GROUP_ALREADY_STARTED': (
    'This group has already started.',
    'Grup ini sudah dimulai.',
  ),
  'GROUP_NOT_STARTED': (
    "This group hasn't started yet.",
    'Grup ini belum dimulai.',
  ),
  'GROUP_START_LOCKED': (
    "The group can't start yet. Some members haven't accepted their invitation.",
    'Grup belum bisa dimulai. Masih ada anggota yang belum menerima '
        'undangan.',
  ),
  'GROUP_START_DATE_INVALID': (
    "The group's start date isn't valid.",
    'Tanggal mulai grup belum valid.',
  ),
  'GROUP_TARGET_DATE_INVALID': (
    "The group's target date isn't valid.",
    'Tanggal target grup belum valid.',
  ),
  'GROUP_TIMEZONE_INVALID': (
    "The group's time zone isn't valid.",
    'Zona waktu grup belum valid.',
  ),
  'GROUP_MODE_UNSUPPORTED': (
    "This group mode isn't supported yet.",
    'Mode grup ini belum didukung.',
  ),
  'GROUP_NAME_REQUIRED': ('Give the group a name.', 'Nama grup wajib diisi.'),
  'GROUP_MEMBER_LIMIT_EXCEEDED': (
    "You've reached your plan's member limit.",
    'Jumlah anggota sudah mencapai batas paketmu.',
  ),
  'GROUP_HOST_LIMIT_EXCEEDED': (
    "You're hosting as many groups as your plan allows.",
    'Kamu sudah menjadi host di grup sebanyak batas paketmu.',
  ),
  'GROUP_MAX_SESSIONS_EXCEEDED': (
    "The group has reached your plan's reading session limit.",
    'Jumlah sesi baca grup sudah mencapai batas paketmu.',
  ),
  'GROUP_HOST_ONLY': (
    'Only the host can do this.',
    'Hanya host yang bisa melakukan ini.',
  ),
  'GROUP_MEMBERS_PENDING': (
    "Some members haven't accepted their invitation yet.",
    'Masih ada anggota yang belum menerima undangan.',
  ),
  'GROUP_NOT_ARCHIVED': (
    "This group isn't archived yet.",
    'Grup ini belum diarsipkan.',
  ),
  'GROUP_INVITATION_INVALID': (
    "This group invitation isn't valid.",
    'Undangan grup ini tidak valid.',
  ),
  'GROUP_INVITATION_EXPIRED': (
    'This group invitation has expired.',
    'Undangan grup ini sudah kedaluwarsa.',
  ),
  'INVITATION_NOT_FOUND': (
    'Invitation not found.',
    'Undangan tidak ditemukan.',
  ),
  'INVITE_CODE_NOT_FOUND': (
    'Invite code not found.',
    'Kode undangan tidak ditemukan.',
  ),
  'INVITE_CLOSED': (
    'This group invitation is closed.',
    'Undangan grup ini sudah ditutup.',
  ),
  'INVITE_ALREADY_CLOSED': (
    'This group invitation is closed.',
    'Undangan grup ini sudah ditutup.',
  ),
  'INVITE_WINDOW_EXPIRED': (
    'The time to join this group has passed.',
    'Masa bergabung grup ini sudah lewat.',
  ),
  'RELAY_SLOT_NOT_FOUND': (
    'This portion was not found.',
    'Porsi ini tidak ditemukan.',
  ),
  'RELAY_SLOT_NOT_OPEN': (
    "This portion isn't open.",
    'Porsi ini tidak sedang terbuka.',
  ),
  'RELAY_SLOT_ALREADY_TAKEN': (
    'Someone else just took this portion.',
    'Porsi ini baru saja diambil orang lain.',
  ),
  'RELAY_SLOT_ALREADY_DONE': (
    'This portion has already been read.',
    'Porsi ini sudah selesai dibaca.',
  ),
  'RELAY_SLOT_RANGE_UNAVAILABLE': (
    "This portion's range is no longer available.",
    'Rentang porsi ini sudah tidak tersedia.',
  ),
  'NOT_YOUR_SLOT': ("This portion isn't yours.", 'Porsi ini bukan milikmu.'),

  // Habit
  'HABIT_NOT_FOUND': ('Habit not found.', 'Kebiasaan tidak ditemukan.'),
  'HABIT_DUPLICATE': (
    'A habit with this name already exists.',
    'Kebiasaan dengan nama ini sudah ada.',
  ),
  'HABIT_DERIVED_READ_ONLY': (
    'This habit is created automatically from your reading, so it cannot be changed.',
    'Kebiasaan ini otomatis dari aktivitas bacaan, jadi tidak bisa diubah.',
  ),

  // Notifikasi & pengingat
  'NOTIFICATION_NOT_FOUND': (
    'Notification not found.',
    'Notifikasi tidak ditemukan.',
  ),
  'NOTIFICATION_CATEGORY_INVALID': (
    "That notification category isn't valid.",
    'Kategori notifikasi belum valid.',
  ),
  'NOTIFICATION_SEND_HOUR_INVALID': (
    "That reminder time isn't valid.",
    'Jam pengingat belum valid.',
  ),
  'NOTIFICATION_SEND_HOUR_CONFLICTS_QUIET_HOURS': (
    'The reminder time overlaps quiet hours.',
    'Jam pengingat bentrok dengan jam tenang.',
  ),
  'REMINDER_KIND_INVALID': (
    "That reminder type isn't valid.",
    'Jenis pengingat belum valid.',
  ),
  'REMINDER_TIMEZONE_INVALID': (
    "The reminder's time zone isn't valid.",
    'Zona waktu pengingat belum valid.',
  ),
  'REMINDER_SEND_HOUR_INVALID': (
    "That reminder time isn't valid.",
    'Jam pengingat belum valid.',
  ),
  'REMINDER_BEHIND_HOUR_INVALID': (
    "That reminder time isn't valid.",
    'Jam pengingat belum valid.',
  ),
  'REMINDER_QUIET_HOURS_INVALID': (
    "Quiet hours aren't valid.",
    'Jam tenang belum valid.',
  ),
  'REMINDER_QUIET_HOURS_TOO_LONG': (
    'The quiet hours range is too long.',
    'Rentang jam tenang terlalu panjang.',
  ),
  'REMINDER_SEND_HOUR_CONFLICTS_QUIET_HOURS': (
    'The reminder time overlaps quiet hours.',
    'Jam pengingat bentrok dengan jam tenang.',
  ),
  'REMINDER_DAILY_LIMIT_EXCEEDED': (
    "You've reached your plan's daily reminder limit.",
    'Jumlah pengingat harian sudah mencapai batas paketmu.',
  ),
  'REMINDER_DEVICE_LIMIT_EXCEEDED': (
    "You've reached your plan's device limit for reminders.",
    'Jumlah perangkat untuk pengingat sudah mencapai batas paketmu.',
  ),
  'REMINDER_PLAN_REQUIRED': (
    'Create a khatam plan first to use reminders.',
    'Buat rencana khatam dulu untuk memakai pengingat.',
  ),
  'REMINDER_TIER_REQUIRED': (
    'This reminder feature is available on certain plans.',
    'Fitur pengingat ini tersedia di paket tertentu.',
  ),

  // Quran
  'MUSHAF_PAGE_NOT_FOUND': (
    'Mushaf page not found.',
    'Halaman mushaf tidak ditemukan.',
  ),
  'TAFSIR_NOT_FOUND': (
    "Tafsir for this ayah isn't available.",
    'Tafsir untuk ayat ini tidak tersedia.',
  ),
  'TAFSIR_SOURCE_INVALID': (
    "That tafsir source isn't valid.",
    'Sumber tafsir belum valid.',
  ),
  'AUDIO_TRACK_NOT_FOUND': ('Audio not found.', 'Audio tidak ditemukan.'),
  'AYAH_AUDIO_NOT_AVAILABLE': (
    "Audio for this ayah isn't available yet.",
    'Audio ayat ini belum tersedia.',
  ),
  'RECITER_NOT_FOUND': ('Reciter not found.', 'Qari tidak ditemukan.'),
  'SAVED_VERSE_NOT_FOUND': (
    'Saved ayah not found.',
    'Ayat simpanan tidak ditemukan.',
  ),

  // Pembelian
  'PURCHASE_RECEIPT_INVALID': (
    "The purchase receipt isn't valid.",
    'Bukti pembelian tidak valid.',
  ),
  'PURCHASE_PRODUCT_UNKNOWN': (
    "That plan isn't recognized.",
    'Paket ini tidak dikenal.',
  ),
  'PURCHASE_PROVIDER_UNAVAILABLE': (
    "The app store can't be reached. Try again later.",
    'Toko aplikasi sedang tidak bisa dihubungi. Coba lagi nanti.',
  ),
  'SUBSCRIPTION_GRANT_INVALID': (
    "The subscription activation isn't valid.",
    'Aktivasi langganan tidak valid.',
  ),
  'SIGNATURE_INVALID': ("The request isn't valid.", 'Permintaan tidak valid.'),
};

const Map<int, (String, String)> _byStatus = {
  400: (
    "The request couldn't be processed. Check the details and try again.",
    'Permintaan belum bisa diproses. Periksa data lalu coba lagi.',
  ),
  401: (
    'Your session has ended. Sign in again to continue.',
    'Sesi kamu sudah berakhir. Masuk lagi untuk melanjutkan.',
  ),
  403: (
    "You don't have access to this action.",
    'Kamu tidak punya akses untuk tindakan ini.',
  ),
  404: (
    'The data you were looking for was not found.',
    'Data yang dicari tidak ditemukan.',
  ),
  408: (
    'The server took too long to respond. Try again.',
    'Server terlalu lama merespons. Coba lagi.',
  ),
  409: (
    'The data has changed. Reload the page and try again.',
    'Data sudah berubah. Muat ulang halaman lalu coba lagi.',
  ),
  413: ('The data sent is too large.', 'Data yang dikirim terlalu besar.'),
  422: (
    'Something in the request is off. Check it and try again.',
    'Data yang dikirim belum sesuai. Periksa lalu coba lagi.',
  ),
  429: (
    'Too many requests. Wait a moment and try again.',
    'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
  ),
  500: (
    'The server is having trouble. Try again later.',
    'Server sedang bermasalah. Coba lagi nanti.',
  ),
  502: (
    'The server is having trouble. Try again later.',
    'Server sedang bermasalah. Coba lagi nanti.',
  ),
  503: (
    'The service is unavailable. Try again later.',
    'Layanan sedang tidak tersedia. Coba lagi nanti.',
  ),
  504: (
    'The server took too long to respond. Try again.',
    'Server terlalu lama merespons. Coba lagi.',
  ),
};

/// Pesan siap tampil untuk error backend: utamakan [code], lalu [statusCode],
/// dalam [language] yang diminta (default English).
String apiErrorMessage({
  String? code,
  int? statusCode,
  AppLanguage language = AppLanguage.defaultLanguage,
}) {
  final isIndonesian = language == AppLanguage.id;
  final mapped = code == null ? null : _byCode[code];
  if (mapped != null) return isIndonesian ? mapped.$2 : mapped.$1;
  final byStatus = statusCode == null ? null : _byStatus[statusCode];
  if (byStatus != null) return isIndonesian ? byStatus.$2 : byStatus.$1;
  if (statusCode != null && statusCode >= 500) {
    return isIndonesian
        ? 'Server sedang bermasalah. Coba lagi nanti.'
        : 'The server is having trouble. Try again later.';
  }
  // Pesan cadangan untuk aksi (snackbar) ketika API tidak mengirim pesan.
  // Halaman galat memakai `QfErrorView`, bukan teks ini.
  return isIndonesian
      ? 'Mohon maaf, terjadi kesalahan server. Coba lagi.'
      : 'Sorry, something went wrong on our server. Try again.';
}

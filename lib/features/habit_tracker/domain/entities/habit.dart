import 'package:equatable/equatable.dart';

import 'habit_reminder.dart';

/// Jenis habit. Dipakai untuk memisahkan checklist sholat (5 waktu) dari habit
/// umum, sekaligus menentukan tampilan & urutannya di layar.
///
/// Nama enum sama persis dengan nilai `category` di `docs/api-contract.md`
/// §12.2, jadi tidak perlu pemetaan tambahan saat kirim atau baca.
enum HabitCategory {
  prayer,
  worship,
  quran,
  selfCare,
  learning,
  other,
  exercise,
  health,
  sleep,
  family,
  work,
  social,
  morning,
  night,
  food,
  finance,
  hobby,
  household,
  creativity,
  writing,
  hygiene,
  reflection,
  productivity,
  cooking,
  language;

  /// Label tampilan (cosmetic, tetap di domain agar katalog & kartu habit
  /// membaca sumber yang sama).
  String get label => switch (this) {
    HabitCategory.prayer => 'Sholat',
    HabitCategory.worship => 'Ibadah',
    HabitCategory.quran => 'Qur\'an',
    HabitCategory.selfCare => 'Perawatan diri',
    HabitCategory.learning => 'Belajar',
    HabitCategory.other => 'Lainnya',
    HabitCategory.exercise => 'Olahraga',
    HabitCategory.health => 'Kesehatan',
    HabitCategory.sleep => 'Tidur',
    HabitCategory.family => 'Keluarga',
    HabitCategory.work => 'Pekerjaan',
    HabitCategory.social => 'Sosial',
    HabitCategory.morning => 'Rutinitas pagi',
    HabitCategory.night => 'Rutinitas malam',
    HabitCategory.food => 'Makan & minum',
    HabitCategory.finance => 'Keuangan',
    HabitCategory.hobby => 'Hobi',
    HabitCategory.household => 'Rumah tangga',
    HabitCategory.creativity => 'Kreativitas',
    HabitCategory.writing => 'Menulis',
    HabitCategory.hygiene => 'Kebersihan',
    HabitCategory.reflection => 'Refleksi',
    HabitCategory.productivity => 'Produktivitas',
    HabitCategory.cooking => 'Memasak',
    HabitCategory.language => 'Bahasa',
  };

  /// Isi notifikasi pengingat habit, satu nada per kategori.
  ///
  /// Judul notifikasi sudah memakai nama habit, jadi teks ini menambah satu hal
  /// saja dan dijaga pendek agar tidak terpotong saat notifikasi diciutkan.
  String get reminderBody => switch (this) {
    HabitCategory.prayer => 'Waktunya sholat. Sebentar aja, dunia bisa nunggu.',
    HabitCategory.worship =>
      'Yuk tunaikan ibadahnya. Sebentar aja, ringan kok.',
    HabitCategory.quran => 'Satu halaman dulu, yuk. Nikmatin pelan-pelan.',
    HabitCategory.selfCare => 'Kamu juga perlu dirawat. Sebentar aja.',
    HabitCategory.learning => 'Coba satu bagian. Kamu bisa kok.',
    HabitCategory.other => 'Satu langkah kecil udah bagus. Mulai, yuk.',
    HabitCategory.exercise => 'Gerak sebentar, yuk. Abis itu badan lebih enak.',
    HabitCategory.health => 'Jangan ditunda terus. Pelan-pelan juga jalan.',
    HabitCategory.sleep => 'Udah malam. Tidur yuk, besok lebih ringan.',
    HabitCategory.family => 'Sapa yang di rumah, yuk. Sebentar aja.',
    HabitCategory.work => 'Satu tugas ini dulu. Kamu bisa, tenang.',
    HabitCategory.social =>
      'Kabarin satu kawan, yuk. Obrolan kecil juga hangat.',
    HabitCategory.morning =>
      'Pagi masih panjang. Mulai aja, nggak usah buru-buru.',
    HabitCategory.night => 'Hari ini udah cukup. Tutup dengan tenang, ya.',
    HabitCategory.food => 'Makan dengan tenang, yuk. Tubuh kamu butuh.',
    HabitCategory.finance => 'Catat satu pengeluaran. Rapikan dikit-dikit.',
    HabitCategory.hobby =>
      'Ambil waktu buat yang kamu suka. Kamu udah kerja keras.',
    HabitCategory.household => 'Beresin satu sudut dulu. Nggak harus semua.',
    HabitCategory.creativity => 'Nggak usah bagus. Bikin sesuatu, apa aja.',
    HabitCategory.writing => 'Tulis satu paragraf. Jelek juga nggak apa-apa.',
    HabitCategory.hygiene =>
      'Bersihin diri, yuk. Biar segar, hati ikut ringan.',
    HabitCategory.reflection => 'Rehat sebentar. Hari ini kamu gimana?',
    HabitCategory.productivity => 'Selesaikan yang ini. Habis itu kamu bebas.',
    HabitCategory.cooking => 'Masak yang simpel aja. Nggak usah ribet.',
    HabitCategory.language => 'Hafal satu kata, yuk. Sedikit juga nambah.',
  };
}

/// Cara habit ditandai selesai dalam sehari.
///
/// - [done]: ceklis biner (selesai / belum).
/// - [increment]: hitungan bertambah sampai mencapai [Habit.target].
enum HabitMode { done, increment }

/// Asal habit. `derivedTilawah` disintesis server dari aktivitas bacaan dan
/// bersifat read-only (`docs/api-contract.md` §12).
enum HabitSource {
  manual,
  derivedTilawah;

  static HabitSource fromWire(String? value) =>
      value == 'derived_tilawah' ? derivedTilawah : manual;

  String get wireValue =>
      this == HabitSource.derivedTilawah ? 'derived_tilawah' : 'manual';
}

/// Status penyimpanan habit. Arsip lunak: riwayat entry tidak dihapus.
enum HabitStatus {
  active,
  archived;

  static HabitStatus fromWire(String? value) =>
      value == 'archived' ? archived : active;

  String get wireValue => this == HabitStatus.archived ? 'archived' : 'active';
}

/// Satu kebiasaan yang bisa dilacak harian.
///
/// [iconKey] adalah identitas ikon murni (string, mis. `sunrise`, `bookOpen`).
/// Domain tidak boleh import Flutter (`AGENTS.md` §2.4), jadi pemetaan string
/// ke `IconData` (Lucide) dilakukan di lapisan presentation, bukan di sini.
class Habit extends Equatable {
  final String id;
  final String title;

  /// Kunci ikon Lucide (tanpa prefiks). Dipetakan di presentation.
  final String iconKey;
  final HabitCategory category;

  /// `true` untuk sholat 5 waktu, dirender sebagai grup khusus di bagian atas.
  final bool isPrayer;

  /// Cara penyelesaian harian (done vs increment).
  final HabitMode mode;

  /// Waktu target dalam sehari (mis. `04:30`, `Setelah Maghrib`). Kosong bila
  /// habit tidak terikat waktu.
  final String scheduleLabel;

  /// Pengingat harian. `null` berarti habit belum pernah diatur pengingatnya.
  /// [Habit.scheduleLabel] bukan sumber jam pengingat — lihat
  /// `docs/habit-reminder.md` §3.
  final HabitReminder? reminder;

  /// Kuota harian untuk mode [increment] (mis. 5 halaman, 8 gelas). `null`
  /// untuk mode [done] atau increment tanpa batas.
  final int? target;

  /// Satuan target (`halaman`, `menit`, `kali`). Dipakai hanya bila [target]
  /// terisi.
  final String targetUnit;

  /// Habit prioritas, ditampilkan paling atas dan diberi penanda pin.
  final bool isPinned;

  /// Asal habit (manual atau turunan aktivitas tilawah).
  final HabitSource source;

  /// `active` atau `archived`; arsip tidak menghapus riwayat.
  final HabitStatus status;

  /// Streak dari server — hari selesai beruntun berakhir kemarin. `null` pada
  /// data lokal (template/seed), sehingga UI menghitung sendiri lewat
  /// [streakAsOf]. Setelah integrasi API, angka server yang dipakai.
  final int? streak;

  /// Selesai hari ini menurut `X-Timezone` yang dikirim klien. `null` pada data
  /// lokal, sehingga [isDoneOn] jatuh ke riwayat tanggal.
  final bool? doneToday;

  /// Tanggal mulai (`yyyy-MM-dd`) kapan habit boleh dicentang. `null` berarti
  /// server memakai hari ini saat dibuat.
  final String? startDate;

  /// Waktu sholat hari ini (hanya untuk checklist sholat). `null` untuk habit
  /// biasa. Dipakai untuk menonaktifkan centang sebelum waktunya tiba.
  final DateTime? scheduledAt;

  /// Hari selesai untuk mode [done] (kunci `yyyy-MM-dd`).
  final Set<String> completedDates;

  /// Hitungan per hari untuk mode [increment] (kunci `yyyy-MM-dd` → jumlah).
  final Map<String, int> progressPerDay;

  const Habit({
    required this.id,
    required this.title,
    required this.iconKey,
    this.category = HabitCategory.other,
    this.isPrayer = false,
    this.mode = HabitMode.done,
    this.scheduleLabel = '',
    this.reminder,
    this.target,
    this.targetUnit = '',
    this.isPinned = false,
    this.source = HabitSource.manual,
    this.status = HabitStatus.active,
    this.streak,
    this.doneToday,
    this.startDate,
    this.scheduledAt,
    this.completedDates = const {},
    this.progressPerDay = const {},
  });

  Habit copyWith({
    String? title,
    String? iconKey,
    String? scheduleLabel,
    HabitReminder? reminder,
    int? target,
    String? targetUnit,
    bool? isPinned,
    Set<String>? completedDates,
    Map<String, int>? progressPerDay,
    int? streak,
    bool? doneToday,
    String? startDate,
    DateTime? scheduledAt,
  }) => Habit(
    id: id,
    title: title ?? this.title,
    iconKey: iconKey ?? this.iconKey,
    category: category,
    isPrayer: isPrayer,
    mode: mode,
    scheduleLabel: scheduleLabel ?? this.scheduleLabel,
    reminder: reminder ?? this.reminder,
    target: target ?? this.target,
    targetUnit: targetUnit ?? this.targetUnit,
    isPinned: isPinned ?? this.isPinned,
    source: source,
    status: status,
    streak: streak ?? this.streak,
    doneToday: doneToday ?? this.doneToday,
    startDate: startDate ?? this.startDate,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    completedDates: completedDates ?? this.completedDates,
    progressPerDay: progressPerDay ?? this.progressPerDay,
  );

  /// Habit puasa dikenali dari judulnya karena skema belum punya penanda
  /// khusus. Dipakai untuk melewatkan pengingat saat haid aktif.
  bool get isFasting {
    final text = title.toLowerCase();
    return text.contains('puasa') ||
        text.contains('fasting') ||
        text.contains('shaum') ||
        text.contains('sawm');
  }

  /// Hitungan pada [date] untuk mode [increment]. `0` bila belum ada.
  int progressOn(DateTime date) => progressPerDay[_key(date)] ?? 0;

  /// Apakah habit dianggap selesai pada [date].
  ///
  /// Untuk hari ini, `doneToday` dari server menang — server yang menentukan
  /// batas hari lewat `X-Timezone`, bukan jam perangkat. Mode [done]: tanggal
  /// tercatat. Mode [increment]: hitungan >= target (atau hitungan > 0 bila
  /// tanpa target).
  bool isDoneOn(DateTime date) {
    if (doneToday != null && _key(date) == _key(DateTime.now())) {
      return doneToday!;
    }
    if (mode == HabitMode.done) return completedDates.contains(_key(date));
    final p = progressOn(date);
    if (target != null) return p >= target!;
    return p > 0;
  }

  /// Apakah habit belum boleh dicentang pada [date] karena [startDate] masih di
  /// depan (`upcoming` pada `docs/api-contract.md` §12.2). Tanggal rusak dari
  /// server diperlakukan sebagai "tanpa startDate".
  bool isUpcomingOn(DateTime date) {
    final raw = startDate;
    final start = raw == null ? null : DateTime.tryParse(raw);
    if (start == null) return false;
    return start.compareTo(DateTime(date.year, date.month, date.day)) > 0;
  }

  /// Streak beruntun berakhir kemarin (bukan hari ini), sehingga "belum selesai
  /// hari ini" tidak memutus streak yang sedang berjalan.
  int streakAsOf(DateTime date) {
    var streak = 0;
    var cursor = date;
    if (!isDoneOn(cursor)) cursor = cursor.subtract(const Duration(days: 1));
    while (isDoneOn(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Jumlah hari selesai dalam bulan berjalan.
  int doneThisMonth(DateTime date) {
    final month = _monthKey(date);
    if (mode == HabitMode.done) {
      return completedDates.where((k) => k.startsWith(month)).length;
    }
    return progressPerDay.keys.where((k) => k.startsWith(month)).length;
  }

  /// Status selesai untuk 7 hari terakhir (termasuk [date]), terbaru di kanan.
  ///
  /// Dipakai strip riwayat mingguan di presentation. Mengembalikan list `bool`
  /// berurutan lama → baru.
  List<bool> last7Days(DateTime date) {
    return List<bool>.generate(7, (i) {
      final day = date.subtract(Duration(days: 6 - i));
      return isDoneOn(day);
    });
  }

  /// Jumlah hari dalam bulan berjalan (denominator progres bulanan).
  static int daysInMonth(DateTime date) =>
      DateTime(date.year, date.month + 1, 0).day;

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String _monthKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}';

  /// Kunci tanggal hari ini (untuk pembaruan progres). Diekspos sebagai helper
  /// statis agar UI tidak menyalin format tanggal.
  static String dateKey(DateTime d) => _key(d);

  @override
  List<Object?> get props => [
    id,
    title,
    iconKey,
    category,
    isPrayer,
    mode,
    scheduleLabel,
    reminder,
    target,
    targetUnit,
    isPinned,
    source,
    status,
    streak,
    doneToday,
    startDate,
    scheduledAt,
    completedDates,
    progressPerDay,
  ];
}

/// Template habit siap pakai, membantu pengguna memulai tanpa mengetik.
class HabitTemplate extends Equatable {
  final String title;
  final String iconKey;
  final HabitCategory category;
  final HabitMode mode;

  /// Jadwal default template (mis. `Setelah Maghrib`).
  final String scheduleLabel;

  /// Target default (mis. 5 halaman). `null` bila tanpa target.
  final int? target;

  /// Satuan target default.
  final String targetUnit;

  const HabitTemplate({
    required this.title,
    required this.iconKey,
    this.category = HabitCategory.other,
    this.mode = HabitMode.done,
    this.scheduleLabel = '',
    this.target,
    this.targetUnit = '',
  });

  @override
  List<Object?> get props => [
    title,
    iconKey,
    category,
    mode,
    scheduleLabel,
    target,
    targetUnit,
  ];
}

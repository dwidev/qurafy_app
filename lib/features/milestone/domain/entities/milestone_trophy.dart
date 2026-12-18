import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Siluet bentuk lencana trofi.
enum TrophyShape {
  shield,
  octagon,
  rosette,
  crown,
  star,
  crescent,
  dome,
  mihrab,
  lantern,
  shamsa,
  gate,
  gem,
  celestial,
  tripleCrown,

  /// Anyaman ketupat: lencana koleksi Ramadan.
  ketupat,

  /// Anyaman ketupat emas berornamen bulan-bintang: lencana Khatam Ramadan.
  ketupatKhatam,

  /// Koin emas 24K ber-bezel fluted dengan cincin relief, untaian laurel, dan mahkota tengah khusus Anggota Pro.
  sovereign,

  /// Medali emas bermahkota khusus tangga Khatam ke-1 hingga ke-10.
  khatamCrown,

  /// Lencana khas keluarga Juz (mushaf dan rub-el-hizb) bertingkat level 1–7.
  juz,

  /// Medali bingkai perunggu-emas generasi awal yang memuat logo Qurafy di tengah.
  pioneerMedallion,

  /// Lencana cakrawala fajar dengan matahari terbit, bulan sabit tipis, dan awan hangat.
  dawnHorizon,

  /// Lencana lentera malam membulat dengan cahaya hangat, bulan sabit, dan bintang.
  nightLantern,

  /// Permata berfaset emas berbingkai bezel berkilau dengan ikon hati-tangan untuk Pendukung Qurafy.
  supporterGem,

  /// Lencana khas keluarga Activity (lembar dan kitab jadwal tilawah) bertingkat level 1–17.
  activity,

  /// Bintang istiqamah 12-sinar emas 24K berujung nyala api dan untaian laurel khusus 100 hari streak.
  streakRadiant,
}

/// Tingkat kelangkaan trofi.
enum TrophyTier {
  /// Tangga awal: slate kelabu perak.
  common,

  /// Tengah tangga: petrol biru laut dalam.
  rare,

  /// Puncak menengah: anggur marun dengan tepi emas.
  epic,

  /// Tingkat tinggi baru: zamrud gelap khas Qurafy dengan kilau bintang 8.
  mythic,

  /// Paling puncak: mahkota emas mulia bercahaya penuh.
  legendary,
}

/// Satu trofi yang bisa diraih: angka target, tingkat warna, label pendek, dan
/// judul grid.
class MilestoneTrophy {
  /// Ambang angka: juz tuntas, jadwal selesai, atau jumlah khatam.
  final int target;

  /// Warna medali: makin tinggi tangganya, makin pekat.
  final TrophyTier tier;

  /// Label pendek di deret profil, mis. `"10"` atau `"Khatam"`.
  final String label;

  /// Judul di grid, mis. `"10 juz"` atau `"Khatam ke-2"`.
  final String title;

  /// Bentuk khusus trofi jika ingin mengesampingkan bentuk bawaan tier.
  final TrophyShape? shape;

  /// Ikon opsional untuk lencana tematik (mis. fajar, malam).
  final IconData? icon;

  /// Teks kustom jika ingin berbeda dari `$target`.
  final String? customLabel;

  /// Berkas gambar/logo opsional (mis. logo Qurafy pada Perintis).
  final String? imageAsset;

  /// Penanda lencana koleksi langka (bukan tangga bertahap biasa).
  final bool isSpecial;

  /// Keterangan atau deskripsi lengkap capaian trofi.
  final String? description;

  /// Kode stabil untuk lencana yang statusnya datang dari BE. Dipakai saat BE
  /// mengirim daftar badge yang sudah didapat; kode tidak boleh berubah setelah
  /// dirilis.
  final String? code;

  /// Jumlah mahkota atau tingkat ornamen emas untuk lencana tangga Khatam (1–10).
  final int? crownCount;

  /// Tingkat ornamen keluarga Juz dari 1 (1 juz) hingga 7 (30 juz penuh).
  final int? juzLevel;

  /// Tingkat ornamen keluarga Activity dari 1 (1 jadwal) hingga 17 (1000 jadwal).
  final int? activityLevel;

  /// Tingkat polesan dan ornamen keluarga Streak dari 1 (10 hari) hingga 7 (100 hari).
  final int? streakLevel;

  const MilestoneTrophy({
    required this.target,
    required this.tier,
    required this.label,
    required this.title,
    this.shape,
    this.icon,
    this.customLabel,
    this.imageAsset,
    this.isSpecial = false,
    this.description,
    this.code,
    this.crownCount,
    this.juzLevel,
    this.activityLevel,
    this.streakLevel,
  });
}

/// Klasifikasi kategori narasi dan generator deskripsi trofi pencapaian.
enum MilestoneTrophyNarrative {
  ramadan,
  pioneer,
  dawn,
  night,
  khatamOrdinal,
  khatamFirst,
  juz,
  schedule,
  streak,
  custom;

  /// Menghasilkan deskripsi pencapaian berdasarkan data trofi atau override.
  static String resolve(MilestoneTrophy trophy, {String? overrideDescription}) {
    if (overrideDescription != null && overrideDescription.isNotEmpty) {
      return overrideDescription;
    }
    if (trophy.description != null && trophy.description!.isNotEmpty) {
      return trophy.description!;
    }
    final title = trophy.title.toLowerCase();
    if (trophy.isSpecial) {
      if (title.contains('ramadan')) {
        return 'Menuntaskan seluruh 30 juz Al-Qur\'an selama bulan suci Ramadan 1448 H.';
      }
      if (title.contains('perintis')) {
        return 'Lencana kehormatan bagi pembaca generasi awal Qurafy pada tahun peluncuran perdana.';
      }
      if (title.contains('fajar')) {
        return 'Konsisten menyelesaikan jadwal tilawah Al-Qur\'an di waktu fajar menyingsing.';
      }
      if (title.contains('malam')) {
        return 'Menyelesaikan tilawah dan tadabbur ayat suci di keheningan malam hari.';
      }
    }
    if (title.contains('khatam ke-')) {
      return 'Dedikasi menuntaskan ${trophy.title} 30 juz Al-Qur\'an bersama Qurafy.';
    }
    if (title == 'khatam' || title == 'khatam 30 juz') {
      return 'Menuntaskan seluruh 30 juz Al-Qur\'an dengan istiqamah.';
    }
    if (title.contains('juz')) {
      return 'Berhasil menuntaskan pembacaan ${trophy.title} Al-Qur\'an.';
    }
    if (title.contains('jadwal')) {
      return 'Dedikasi menuntaskan ${trophy.title} tilawah harian bersama Qurafy.';
    }
    if (title.contains('streak')) {
      return 'Konsisten menjaga rutinitas membaca Al-Qur\'an selama ${trophy.title}.';
    }
    return 'Pencapaian istimewa membaca Al-Qur\'an bersama Qurafy.';
  }
}

/// Tangga juz: lencana khas mushaf dan rub-el-hizb yang meningkat ornamennya
/// dari 1 juz hingga puncak Al-Qur'an lengkap 30 juz.
const List<MilestoneTrophy> kJuzTrophies = [
  MilestoneTrophy(
    target: 1,
    tier: TrophyTier.common,
    shape: TrophyShape.juz,
    juzLevel: 1,
    label: '1',
    title: '1 juz',
    code: 'juz_1',
  ),
  MilestoneTrophy(
    target: 5,
    tier: TrophyTier.common,
    shape: TrophyShape.juz,
    juzLevel: 2,
    label: '5',
    title: '5 juz',
    code: 'juz_5',
  ),
  MilestoneTrophy(
    target: 10,
    tier: TrophyTier.rare,
    shape: TrophyShape.juz,
    juzLevel: 3,
    label: '10',
    title: '10 juz',
    code: 'juz_10',
  ),
  MilestoneTrophy(
    target: 15,
    tier: TrophyTier.rare,
    shape: TrophyShape.juz,
    juzLevel: 4,
    label: '15',
    title: '15 juz',
    code: 'juz_15',
  ),
  MilestoneTrophy(
    target: 20,
    tier: TrophyTier.epic,
    shape: TrophyShape.juz,
    juzLevel: 5,
    label: '20',
    title: '20 juz',
    code: 'juz_20',
  ),
  MilestoneTrophy(
    target: 25,
    tier: TrophyTier.mythic,
    shape: TrophyShape.juz,
    juzLevel: 6,
    label: '25',
    title: '25 juz',
    code: 'juz_25',
  ),
  MilestoneTrophy(
    target: 30,
    tier: TrophyTier.legendary,
    shape: TrophyShape.juz,
    juzLevel: 7,
    label: '30 juz',
    title: 'Khatam 30 juz',
    code: 'juz_30',
  ),
];

/// Kegiatan: jumlah jadwal tilawah yang sudah dituntaskan bersama Qurafy,
/// berbentuk lembar hingga kitab jadwal agung bertingkat level 1–17.
const List<MilestoneTrophy> kActivityTrophies = [
  MilestoneTrophy(
    target: 1,
    tier: TrophyTier.common,
    shape: TrophyShape.activity,
    activityLevel: 1,
    label: '1',
    title: '1 jadwal',
    code: 'activity_1',
  ),
  MilestoneTrophy(
    target: 10,
    tier: TrophyTier.common,
    shape: TrophyShape.activity,
    activityLevel: 2,
    label: '10',
    title: '10 jadwal',
    code: 'activity_10',
  ),
  MilestoneTrophy(
    target: 25,
    tier: TrophyTier.common,
    shape: TrophyShape.activity,
    activityLevel: 3,
    label: '25',
    title: '25 jadwal',
    code: 'activity_25',
  ),
  MilestoneTrophy(
    target: 50,
    tier: TrophyTier.common,
    shape: TrophyShape.activity,
    activityLevel: 4,
    label: '50',
    title: '50 jadwal',
    code: 'activity_50',
  ),
  MilestoneTrophy(
    target: 75,
    tier: TrophyTier.common,
    shape: TrophyShape.activity,
    activityLevel: 5,
    label: '75',
    title: '75 jadwal',
    code: 'activity_75',
  ),
  MilestoneTrophy(
    target: 100,
    tier: TrophyTier.rare,
    shape: TrophyShape.activity,
    activityLevel: 6,
    label: '100',
    title: '100 jadwal',
    code: 'activity_100',
  ),
  MilestoneTrophy(
    target: 150,
    tier: TrophyTier.rare,
    shape: TrophyShape.activity,
    activityLevel: 7,
    label: '150',
    title: '150 jadwal',
    code: 'activity_150',
  ),
  MilestoneTrophy(
    target: 200,
    tier: TrophyTier.rare,
    shape: TrophyShape.activity,
    activityLevel: 8,
    label: '200',
    title: '200 jadwal',
    code: 'activity_200',
  ),
  MilestoneTrophy(
    target: 250,
    tier: TrophyTier.epic,
    shape: TrophyShape.activity,
    activityLevel: 9,
    label: '250',
    title: '250 jadwal',
    code: 'activity_250',
  ),
  MilestoneTrophy(
    target: 300,
    tier: TrophyTier.epic,
    shape: TrophyShape.activity,
    activityLevel: 10,
    label: '300',
    title: '300 jadwal',
    code: 'activity_300',
  ),
  MilestoneTrophy(
    target: 400,
    tier: TrophyTier.mythic,
    shape: TrophyShape.activity,
    activityLevel: 11,
    label: '400',
    title: '400 jadwal',
    code: 'activity_400',
  ),
  MilestoneTrophy(
    target: 500,
    tier: TrophyTier.legendary,
    shape: TrophyShape.activity,
    activityLevel: 12,
    label: '500',
    title: '500 jadwal',
    code: 'activity_500',
  ),
  MilestoneTrophy(
    target: 600,
    tier: TrophyTier.legendary,
    shape: TrophyShape.activity,
    activityLevel: 13,
    label: '600',
    title: '600 jadwal',
    code: 'activity_600',
  ),
  MilestoneTrophy(
    target: 700,
    tier: TrophyTier.legendary,
    shape: TrophyShape.activity,
    activityLevel: 14,
    label: '700',
    title: '700 jadwal',
    code: 'activity_700',
  ),
  MilestoneTrophy(
    target: 800,
    tier: TrophyTier.legendary,
    shape: TrophyShape.activity,
    activityLevel: 15,
    label: '800',
    title: '800 jadwal',
    code: 'activity_800',
  ),
  MilestoneTrophy(
    target: 900,
    tier: TrophyTier.legendary,
    shape: TrophyShape.activity,
    activityLevel: 16,
    label: '900',
    title: '900 jadwal',
    code: 'activity_900',
  ),
  MilestoneTrophy(
    target: 1000,
    tier: TrophyTier.legendary,
    shape: TrophyShape.activity,
    activityLevel: 17,
    label: '1000',
    title: '1000 jadwal',
    code: 'activity_1000',
  ),
];

/// Tangga khatam 30 juz berulang (ke-1 sampai ke-10), seluruhnya bernuansa emas
/// bermahkota sesuai hitungan khatam.
const List<MilestoneTrophy> kKhatamTrophies = [
  MilestoneTrophy(
    target: 1,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 1,
    label: 'Ke-1',
    title: 'Khatam ke-1',
    code: 'khatam_1',
  ),
  MilestoneTrophy(
    target: 2,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 2,
    label: 'Ke-2',
    title: 'Khatam ke-2',
    code: 'khatam_2',
  ),
  MilestoneTrophy(
    target: 3,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 3,
    label: 'Ke-3',
    title: 'Khatam ke-3',
    code: 'khatam_3',
  ),
  MilestoneTrophy(
    target: 4,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 4,
    label: 'Ke-4',
    title: 'Khatam ke-4',
    code: 'khatam_4',
  ),
  MilestoneTrophy(
    target: 5,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 5,
    label: 'Ke-5',
    title: 'Khatam ke-5',
    code: 'khatam_5',
  ),
  MilestoneTrophy(
    target: 6,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 6,
    label: 'Ke-6',
    title: 'Khatam ke-6',
    code: 'khatam_6',
  ),
  MilestoneTrophy(
    target: 7,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 7,
    label: 'Ke-7',
    title: 'Khatam ke-7',
    code: 'khatam_7',
  ),
  MilestoneTrophy(
    target: 8,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 8,
    label: 'Ke-8',
    title: 'Khatam ke-8',
    code: 'khatam_8',
  ),
  MilestoneTrophy(
    target: 9,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 9,
    label: 'Ke-9',
    title: 'Khatam ke-9',
    code: 'khatam_9',
  ),
  MilestoneTrophy(
    target: 10,
    tier: TrophyTier.legendary,
    shape: TrophyShape.khatamCrown,
    crownCount: 10,
    label: 'Ke-10',
    title: 'Khatam ke-10',
    code: 'khatam_10',
  ),
];

/// Tangga istiqamah: jumlah hari membaca berturut-turut tanpa jeda, dengan
/// siluet ringan terpoles halus bertingkat level 1–7 hingga puncak 100 hari.
const List<MilestoneTrophy> kStreakTrophies = [
  MilestoneTrophy(
    target: 10,
    tier: TrophyTier.common,
    shape: TrophyShape.shield,
    streakLevel: 1,
    label: '10',
    title: '10 hari streak',
    code: 'streak_10',
  ),
  MilestoneTrophy(
    target: 20,
    tier: TrophyTier.rare,
    shape: TrophyShape.octagon,
    streakLevel: 2,
    label: '20',
    title: '20 hari streak',
    code: 'streak_20',
  ),
  MilestoneTrophy(
    target: 30,
    tier: TrophyTier.rare,
    shape: TrophyShape.octagon,
    streakLevel: 3,
    label: '30',
    title: '30 hari streak',
    code: 'streak_30',
  ),
  MilestoneTrophy(
    target: 40,
    tier: TrophyTier.epic,
    shape: TrophyShape.rosette,
    streakLevel: 4,
    label: '40',
    title: '40 hari streak',
    code: 'streak_40',
  ),
  MilestoneTrophy(
    target: 50,
    tier: TrophyTier.epic,
    shape: TrophyShape.rosette,
    streakLevel: 5,
    label: '50',
    title: '50 hari streak',
    code: 'streak_50',
  ),
  MilestoneTrophy(
    target: 75,
    tier: TrophyTier.mythic,
    shape: TrophyShape.star,
    streakLevel: 6,
    label: '75',
    title: '75 hari streak',
    code: 'streak_75',
  ),
  MilestoneTrophy(
    target: 100,
    tier: TrophyTier.legendary,
    shape: TrophyShape.streakRadiant,
    streakLevel: 7,
    label: '100',
    title: '100 hari streak',
    code: 'streak_100',
  ),
];

/// Koleksi langka: momentum eksklusif, tahun rilis, dan waktu ibadah utama.
const List<MilestoneTrophy> kSpecialTrophies = [
  MilestoneTrophy(
    target: 2026,
    tier: TrophyTier.mythic,
    shape: TrophyShape.pioneerMedallion,
    imageAsset: 'assets/logo.png',
    label: '2026',
    title: 'Perintis Qurafy',
    code: 'pioneer_qurafy',
    description: 'Lencana kehormatan bagi pembaca generasi awal Qurafy pada tahun peluncuran perdana.',
    isSpecial: true,
  ),
  MilestoneTrophy(
    target: 2027,
    tier: TrophyTier.legendary,
    shape: TrophyShape.ketupatKhatam,
    icon: LucideIcons.moonStar,
    label: '1448 H',
    title: 'Khatam Ramadan 1448 H',
    code: 'ramadan_khatam_2027',
    description: 'Menuntaskan seluruh 30 juz Al-Qur\'an selama bulan suci Ramadan 1448 H.',
    isSpecial: true,
  ),
  MilestoneTrophy(
    target: 1,
    tier: TrophyTier.epic,
    shape: TrophyShape.dawnHorizon,
    icon: LucideIcons.sunMedium,
    label: 'Fajar',
    title: 'Penjaga Fajar',
    code: 'dawn_guard',
    description: 'Konsisten menyelesaikan jadwal tilawah Al-Qur\'an di waktu fajar menyingsing.',
    isSpecial: true,
  ),
  MilestoneTrophy(
    target: 1,
    tier: TrophyTier.epic,
    shape: TrophyShape.nightLantern,
    icon: LucideIcons.sparkles,
    label: 'Malam',
    title: 'Penjaga Malam',
    code: 'night_guard',
    description: 'Menyelesaikan tilawah dan tadabbur ayat suci di keheningan malam hari.',
    isSpecial: true,
  ),
  MilestoneTrophy(
    target: 2027,
    tier: TrophyTier.rare,
    shape: TrophyShape.ketupat,
    label: '1448 H',
    title: 'Ramadan 1448 H',
    code: 'ramadan_presence_2027',
    description: 'Koleksi langka: hadir dan beraktivitas di Qurafy selama Ramadan 1448 H.',
    isSpecial: true,
  ),
  MilestoneTrophy(
    target: 1,
    tier: TrophyTier.legendary,
    shape: TrophyShape.supporterGem,
    icon: LucideIcons.heartHandshake,
    label: 'Pendukung',
    title: 'Pendukung Qurafy',
    code: 'supporter_qurafy',
    description: 'Lencana apresiasi bagi pembaca yang ikut mendukung keberlanjutan Qurafy bebas iklan.',
    isSpecial: true,
  ),
  MilestoneTrophy(
    target: 1,
    tier: TrophyTier.legendary,
    shape: TrophyShape.sovereign,
    icon: LucideIcons.crown,
    label: 'Pro',
    title: 'Anggota Pro',
    code: 'first_pro_member',
    description: 'Lencana kehormatan eksklusif saat pertama kali bergabung menjadi anggota Qurafy Pro.',
    isSpecial: true,
  ),
];

/// Seluruh 48 lencana, urut keluarga seperti di layar Pencapaian.
const List<MilestoneTrophy> kAllTrophies = [
  ...kJuzTrophies,
  ...kActivityTrophies,
  ...kKhatamTrophies,
  ...kStreakTrophies,
  ...kSpecialTrophies,
];

final Map<String, MilestoneTrophy> _trophiesByCode = {
  for (final trophy in kAllTrophies)
    if (trophy.code != null) trophy.code!: trophy,
};

/// Lencana untuk kode dari server (`milestone.newlyUnlocked`).
///
/// Kode tak dikenal sengaja menghasilkan `null`: contract §13.1 mewajibkan
/// klien mengabaikannya supaya lencana baru dari server tidak membuat crash
/// sebelum katalog aplikasi ikut diperbarui.
MilestoneTrophy? milestoneTrophyByCode(String code) => _trophiesByCode[code];

extension MilestoneTrophySorting on Iterable<MilestoneTrophy> {
  /// Urut dari lencana paling bergengsi (legendary → mythic → epic → rare →
  /// common), supaya carousel dan tumpukan ikon dimulai dari yang tertinggi.
  /// Lencana dengan tier sama mempertahankan urutan asal dari server.
  List<MilestoneTrophy> sortedByTier() {
    final indexed = toList().asMap().entries.toList();
    indexed.sort((a, b) {
      final byTier = b.value.tier.index.compareTo(a.value.tier.index);
      return byTier != 0 ? byTier : a.key.compareTo(b.key);
    });
    return [for (final entry in indexed) entry.value];
  }
}

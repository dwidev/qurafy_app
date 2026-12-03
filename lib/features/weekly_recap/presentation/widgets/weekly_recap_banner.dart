import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../home/presentation/widgets/home_card.dart';
import '../../domain/entities/weekly_recap.dart';

/// Kartu rekap pekan lalu di Home — laporan kecil yang tampil sekali sepekan.
///
/// ## Sederhana dan bersih
///
/// Kartu ini sengaja **tidak** memakai gradien, chip, tombol, atau deretan
/// statistik. Ia hanya menyampaikan satu hal: pekan lalu kamu membaca sekian
/// menit, dan inilah bentuk harinya. Semua sisanya sengaja dibiarkan keluar —
/// nama plan, rentang surah, perbandingan target, jumlah halaman — karena
/// rekap lengkapnya ada di halaman detail, satu ketukan jauhnya. Kartu yang
/// menampilkan semuanya sekaligus tidak lagi jadi ringkasan; ia jadi halaman
/// yang diperkecil.
///
/// Memakai [HomeCard] agar menyatu dengan kartu-kartu dashboard lainnya: putih,
/// garis tepi tipis, tanpa bayangan. Rekap tidak perlu berteriak untuk dibaca.
///
/// Seluruh kartu dapat diketuk untuk membuka detail — tidak ada tombol
/// terpisah. Badan yang bisa diketuk sudah cukup sebagai janji; menambahkan
/// tombol di bawahnya hanya mengulang hal yang sama dengan bobot lebih.
///
/// Banner hanya untuk **laporan berisi**: ia dirender hanya saat
/// [WeeklyRecap.isEmpty] bernilai `false` (lihat [WeeklyRecapBannerHost]).
/// Pekan tanpa aktivitas tidak menampilkan wadah kosong berisi ajakan.
class WeeklyRecapBanner extends StatelessWidget {
  final WeeklyRecap recap;
  final VoidCallback onDismiss;
  final VoidCallback onTapDetail;

  const WeeklyRecapBanner({
    super.key,
    required this.recap,
    required this.onDismiss,
    required this.onTapDetail,
  });

  /// Keterangan di samping angka menit.
  ///
  /// Menyebut pecahan grup hanya bila pekan itu memang punya bacaan Khatam
  /// Bareng. Kartu ini sengaja satu baris: menambahkan baris kedua untuk
  /// pecahan akan mengubahnya dari ringkasan menjadi tabel, padahal rincian
  /// lengkapnya sudah ada di halaman rekap.
  String _subtitle(BuildContext context) {
    final l10n = context.l10n;
    if (!recap.hasGroupReading) {
      return l10n.recapBannerSubtitle(recap.weekLabel);
    }
    final group = recap.totalGroupReading.minutes;
    return l10n.recapBannerSubtitleWithGroup(group, recap.weekLabel);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return HomeCard(
      onTap: onTapDetail,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Label + tutup ────────────────────────────────────────────
          Row(
            children: [
              Icon(LucideIcons.calendarCheck, size: 13, color: colors.accent),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  l10n.recapBannerTitle,
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              // Tutup kecil dan redup: ia jalan keluar, bukan aksi. Ukurannya
              // di bawah ikon lain supaya tidak menarik mata lebih dulu
              // daripada isi laporannya.
              GestureDetector(
                onTap: onDismiss,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(QurafySpacing.space1),
                  child: Icon(LucideIcons.x, size: 14, color: colors.faint),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${recap.totalReading.minutes}',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                  fontSize: 22.0,
                  letterSpacing: -0.3,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _subtitle(context),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // ── Bentuk pekan: 7 batang ───────────────────────────────────
          _DayBars(days: recap.dailyBreakdown),
        ],
      ),
    );
  }
}

/// Tujuh batang **padat**, satu per hari pekan itu.
///
/// Tinggi batang mewakili menit bacanya; warna mewakili keadaannya. Ia
/// menggantikan deretan kotak + nama hari: tanpa label, bentuk pekan tetap
/// terbaca — hari mana yang penuh, mana yang kosong — dan kartunya jadi jauh
/// lebih tenang. Nama hari sudah ada di halaman detail.
///
/// ## Padat, bukan ramping
///
/// Tiap batang **mengisi** sepertujuh lebar kartu (lewat `Expanded`), hanya
/// dipisah celah tipis 4px. Versi ramping sebelumnya menyisakan terlalu
/// banyak udara di antara batang sehingga grafiknya terbaca sebagai titik-titik,
/// bukan sebagai kolom yang menopang cerita pekan. Bentuk padat ini membuat
/// ketujuh hari terlihat sebagai satu blok yang utuh, tanpa kehilangan
/// batas antar harinya.
///
/// Skala tinggi dimulai dari 6px (bukan nol) supaya hari yang kosong
/// tetap terlihat sebagai batang pendek — yang kosong justru bagian dari cerita
/// pekan itu.
///
/// ## Warna: gradasi terang → gelap yang mengalir
///
/// Ketujuh batang **bukan** tujuh warna yang dihitung satu per satu. Seluruh
/// baris dibungkus **satu** [ShaderMask] berisi gradien horizontal; tiap batang
/// lalu mengambil warna gradien itu di posisinya. Hasilnya gradasi yang
/// **mengalir mulus** dari kiri ke kanan, seperti satu bilah yang dipotong-potong
/// — bukan deret blok warna yang berubah di batas tiap hari.
///
/// Rentang warnanya kini **terang → gelap**: pekan dimulai dari hijau muda yang
/// nyaris menyatu dengan permukaan kartu, lalu meruncing ke hijau pekat di ujung
/// kanan. Arahnya sengaja begitu — hari-hari awal terbaca ringan, dan bobot
/// warnanya menumpuk di ujung, seperti pekan yang makin mengisi. Hijau pekatnya
/// tetap satu keluarga `accent` ([colors.accentDeep]), bukan hijau asing, supaya
/// kartu ini masih terbaca sebagai milik dashboard yang sama.
///
/// Tiga berhenti (stop), bukan dua: titik terangnya ditahan sedikit lebih lama
/// di kiri supaya batang pertama tidak langsung "menyala", dan perpindahannya
/// baru terasa di paruh kanan. Dua warna saja membuat gradasinya terbagi rata
/// dan kehilangan rasa "perjalanan" itu.
///
/// Karena shader-nya global, hari **tanpa bacaan** pun ikut gradasi dan bukan
/// abu: hanya **tinggi** batangnya yang membedakan, dan itu tepat — pekan
/// dengan jeda di tengah tetap terbaca sebagai satu rentang yang mengalir,
/// dengan satu batang pendek di tengahnya.
class _DayBars extends StatelessWidget {
  final List<WeeklyDayBreakdown> days;

  const _DayBars({required this.days});

  /// Celah tipis antar batang. Cukup untuk memisahkan hari, cukup kecil untuk
  /// membuat ketujuhnya terbaca sebagai satu blok.
  static const double _gap = 4.0;

  static const double _minHeight = 6.0;
  static const double _maxHeight = 34.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Skala memakai `seconds`, bukan menit: sumbernya `schedules[]` dan
    // `seconds` adalah nilai mentah yang tidak dibulatkan, jadi batang tidak
    // kehilangan bentuk karena pembulatan menit.
    //
    // Yang diukur adalah **total hari** (personal + grup). Bila hanya personal
    // yang dipakai, hari yang dibaca lewat Khatam Bareng saja akan tampak
    // kosong padahal hari itu aktif.
    final maxSeconds = days.fold<int>(
      0,
      (max, d) => _daySeconds(d) > max ? _daySeconds(d) : max,
    );

    // Gradien terang → gelap dalam satu keluarga `accent`. Ujung terangnya
    // alpha rendah supaya batang pertama masih terbaca sebagai bagian dari
    // permukaan kartu; ujung gelapnya memakai `accentDeep` penuh, hijau pekat
    // yang sama dengan penanda "grup" di grafik lain — bukan hijau baru.
    final gradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        colors.accent.withValues(alpha: 0.28),
        colors.accent.withValues(alpha: 0.85),
        colors.accentDeep,
      ],
      stops: const [0.0, 0.55, 1.0],
    );

    final bars = SizedBox(
      height: _maxHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) const SizedBox(width: _gap),
            // Tiap batang merebut porsi lebar yang sama: itulah yang membuat
            // grafiknya padat dan rata, bukan deret titik di tengah ruang.
            Expanded(child: _bar(days[i], maxSeconds)),
          ],
        ],
      ),
    );

    // ShaderMask mewarnai **seluruh baris sekaligus**: warna tiap batang jatuh
    // dari posisinya di gradien, bukan dihitung sendiri-sendiri. Di bawahnya
    // batang cukup digambar opaque (putih), shader yang menentukan warnanya.
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: bars,
    );
  }

  /// Total detik baca hari itu — personal **dan** grup.
  ///
  /// Dijumlah dari `schedules[]`, satu-satunya sumber angka harian setelah
  /// contract §8.3 menghapus field level hari.
  static int _daySeconds(WeeklyDayBreakdown day) =>
      day.duration.seconds + day.groupDuration.seconds;

  Widget _bar(WeeklyDayBreakdown day, int maxSeconds) {
    final double height = maxSeconds == 0
        ? _minHeight
        : _minHeight +
              (_maxHeight - _minHeight) * (_daySeconds(day) / maxSeconds);

    return Container(
      height: height,
      decoration: BoxDecoration(
        // Warna placeholder; ShaderMask di atasnya yang menggantinya dengan
        // potongan gradien di posisi batang ini.
        color: Colors.white,
        // Sudut membulat kecil saja: batang padat dengan ujung terlalu bulat
        // terbaca sebagai pil, bukan sebagai kolom.
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/utils/reading_duration.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/khatam_archive_totals.dart';
import 'khatam_archive_summary.dart';

/// Kartu "Distribusi waktu": sebaran bacaan per window sholat.
///
/// Ditampilkan sebagai bar proporsional, bukan tabel angka: yang ingin dibaca
/// pengguna adalah *kapan* ia paling banyak membaca, dan panjang bar
/// menyampaikan itu lebih cepat daripada persentase.
///
/// Server hanya mengirim window yang ada bacaannya, jadi daftar ini bisa lebih
/// pendek dari tujuh window — tidak ada bar kosong yang perlu dijelaskan.
class KhatamPrayerDistributionCard extends StatelessWidget {
  const KhatamPrayerDistributionCard({
    super.key,
    required this.windows,
    this.mostReadWindow,
  });

  final List<KhatamPrayerWindowStat> windows;

  /// Kunci window dengan bacaan terbanyak; barisnya ditandai.
  final String? mostReadWindow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (windows.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16.0, 15.0, 16.0, 14.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: qfCardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribusi waktu',
            style: typography.body.copyWith(
              fontSize: 15.0,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.2,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: 3.0),
          Text(
            'Kapan bacaan paling banyak terjadi, dihitung dari waktu mulai '
            'tiap sesi.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          for (var i = 0; i < windows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10.0),
            _WindowBar(
              window: windows[i],
              isTop: windows[i].key == mostReadWindow,
            ),
          ],
        ],
      ),
    );
  }
}

class _WindowBar extends StatelessWidget {
  const _WindowBar({required this.window, required this.isTop});

  final KhatamPrayerWindowStat window;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Bar dipakai untuk perbandingan durasi; sesi dan halaman jadi keterangan
    // pendukungnya. Porsi memakai `secondsPct` karena durasi paling mewakili
    // "banyak membaca".
    final fraction = (window.secondsPct / 100).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                window.label.isEmpty ? window.key : window.label,
                style: typography.body.copyWith(
                  // Teks tidak dipudar: semua label tetap `ink` penuh supaya
                  // terbaca. Peringkat ditandai lewat ketebalan saja.
                  color: colors.ink,
                  fontSize: 13.0,
                  fontWeight: isTop ? FontWeight.w600 : FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              '${window.secondsPct}%',
              style: typography.caption.copyWith(
                // Teks tidak dipudar: semua persen tetap `ink` penuh supaya
                // terbaca. Peringkat ditandai lewat ketebalan saja.
                color: colors.ink,
                fontSize: 11.5,
                fontWeight: isTop ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5.0),
        // Rel abu-abu selebar kartu; isinya tumbuh sesuai porsi.
        //
        // Warna isi memakai gradient yang sama persis dengan progress bar
        // Qurafy. Bar non-teratas hanya dipudarkan opacity-nya, bukan diberi
        // hue lain — hue tetap satu, yang berbeda hanya intensitasnya.
        ClipRRect(
          borderRadius: BorderRadius.circular(3.0),
          child: SizedBox(
            height: 5.0,
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: colors.edgeSoft)),
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fraction,
                    // `DecoratedBox` butuh ukuran dari induknya — tanpa
                    // `SizedBox.expand` ia mengukur nol dan gradient tidak
                    // tergambar sama sekali.
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: qfProgressGradient(
                          isDark: context.theme.brightness == Brightness.dark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 3.0),
        // Satu keterangan ringkas, bukan tiga angka terpisah. Yang penting
        // dibaca cepat: berapa lama, dan dari berapa sesi.
        Text(
          '${_formatSeconds(window.seconds)} · ${window.sessions} sesi',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }

  /// Detik diringkas: "1 j 30 m", "45 m", atau "<1 m" untuk durasi sangat kecil.
  ///
  /// Satu-satunya tempat yang masih memecah detik, karena
  /// `prayerDistribution.<window>` pada contract §3.16 memang **hanya** mengirim
  /// `seconds` — tidak ada `minutes`/`hours` per window. Bila backend kelak
  /// menambahkan objek durasi di sana, ganti pemanggilnya ke
  /// [_formatReadingDuration].
  String _formatSeconds(int totalSeconds) {
    if (totalSeconds <= 0) return '0 m';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    if (hours > 0) return minutes > 0 ? '$hours j $minutes m' : '$hours j';
    if (minutes == 0) return '<1 m';
    return '$minutes m';
  }
}

/// Kartu "Rekap total": angka agregat plan yang tidak masuk kartu rincian.
///
/// Memakai [KhatamMetricGrid] yang sama dengan kartu rincian — bukan daftar
/// baris label/nilai. Dengan begitu seluruh halaman hanya punya **satu** cara
/// menyajikan angka: nilai tebal di atas, label kecil di bawah, dipisah garis
/// rambut. Sembilan baris teks menjadi lima baris grid.
class KhatamTotalsCard extends StatelessWidget {
  const KhatamTotalsCard({super.key, required this.totals});

  final KhatamArchiveTotals totals;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final metrics = <KhatamSummaryMetric>[
      KhatamSummaryMetric(
        icon: Icons.event_available_outlined,
        label: 'Hari tuntas',
        value: '${totals.completedDays}',
      ),
      KhatamSummaryMetric(
        icon: Icons.event_busy_outlined,
        label: 'Hari terlewat',
        value: '${totals.missedDays}',
      ),
      // Hanya muncul bila memang ada hari tanpa status persisted — arsip lama.
      if (totals.unrecordedDays > 0)
        KhatamSummaryMetric(
          icon: Icons.help_outline,
          label: 'Tanpa status',
          value: '${totals.unrecordedDays}',
        ),
      KhatamSummaryMetric(
        icon: Icons.repeat,
        label: 'Total sesi',
        value: '${totals.sessions}',
      ),
      KhatamSummaryMetric(
        icon: Icons.hourglass_bottom,
        label: 'Sesi terlama',
        value: _formatReadingDuration(totals.longestSession),
      ),
      KhatamSummaryMetric(
        icon: Icons.schedule,
        label: 'Total waktu',
        value: _formatReadingDuration(totals.totalReading),
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 14.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: qfCardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              'Rekap total',
              style: typography.body.copyWith(
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.1,
                color: colors.ink,
              ),
            ),
          ),
          KhatamMetricGrid(metrics: metrics),

          // Tadabbur adalah hal yang paling pribadi di arsip ini, jadi ia
          // mendapat barisnya sendiri — bukan sel grid ke-tujuh yang setara
          // dengan angka lain.
          if (totals.reflections > 0) ...[
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Container(height: 1.0, color: colors.edgeSoft),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: Text(
                '${totals.reflections} hari punya tadabbur tersimpan.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Durasi server diringkas menjadi bentuk paling pendek yang tetap jujur.
  ///
  /// Memakai [ReadingDuration.minutes] dari backend — klien tidak memecah
  /// detik sendiri. Cabang `<1 menit` hanya untuk durasi yang memang
  /// sub-menit menurut server (`minutes == 0` tetapi `seconds > 0`).
  static String _formatReadingDuration(ReadingDuration duration) {
    if (duration.isEmpty) return '0 menit';
    if (duration.minutes <= 0) return '<1 menit';
    final hours = duration.minutes ~/ 60;
    final minutes = duration.minutes % 60;
    if (hours > 0) {
      return minutes > 0 ? '$hours jam $minutes menit' : '$hours jam';
    }
    return '$minutes menit';
  }
}

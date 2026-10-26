import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/utils/reading_duration.dart';
import '../../../analytics/presentation/widgets/analytics_section_card.dart';
import '../../domain/entities/khatam_archive.dart';

/// Kartu satu arsip khatam di daftar "Arsip Khatam".
///
/// Bentuknya sengaja mengikuti kartu Statistik (lihat `AnalyticsSectionCard`):
/// permukaan putih sudut 20 dengan bayangan lembut, judul di kiri atas, lalu
/// **grid metrik 2 kolom bergaris rambut** alih-alih baris fakta berikon.
/// Sebelumnya kartu ini memakai sudut 12 tanpa bayangan dan tiga fakta
/// berderet yang membuat tinggi tiap kartu berbeda-beda; grid membuat semua
/// kartu setinggi serupa sehingga daftar terbaca tenang.
///
/// Informasi yang ditampilkan tetap sama isinya, hanya ditata ulang:
/// rentang tanggal di atas, lalu hari / halaman / durasi / surah sebagai
/// metrik — angka besar di atas, label kecil di bawah.
class KhatamArchiveCard extends StatelessWidget {
  const KhatamArchiveCard({
    super.key,
    required this.archive,
    required this.onTap,
  });

  final KhatamArchive archive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final startDate = DateFormat(
      'd MMM yyyy',
      'id_ID',
    ).format(archive.startDate);
    final completedDate = DateFormat(
      'd MMM yyyy',
      'id_ID',
    ).format(archive.completedAt.toLocal());

    return Semantics(
      button: true,
      label: 'Buka arsip ${archive.title}',
      child: AnalyticsSectionCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Kepala: judul + chevron ────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    archive.title,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontSize: 15.0,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.2,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space2),
                Icon(LucideIcons.chevronRight, color: colors.faint, size: 18.0),
              ],
            ),
            const SizedBox(height: QurafySpacing.space1),
            Text(
              '$startDate — $completedDate',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.0,
                letterSpacing: 0.2,
              ),
            ),

            const AnalyticsCardRule(),

            // ── Metrik: hari, halaman, durasi, surah ───────────────────
            //
            // Empat metrik = dua baris penuh, jadi tak ada sel menggantung di
            // kanan yang membuat kartu terlihat timpang.
            AnalyticsMetricGrid(
              metrics: [
                AnalyticsMetric(label: 'Hari', value: '${archive.totalDays}'),
                AnalyticsMetric(
                  label: 'Halaman',
                  value: '${archive.pagesRead}',
                ),
                AnalyticsMetric(
                  label: 'Waktu baca',
                  value: _formatDuration(archive.totalReading),
                ),
                AnalyticsMetric(
                  label: 'Surah awal',
                  value: archive.startingSurah.name,
                ),
              ],
            ),

            // Catatan penyesuaian target, bila ada. Diletakkan sebagai kaki
            // kartu — informasi tambahan, bukan metrik utama.
            if ((archive.adjustmentCount ?? 0) > 0) ...[
              const AnalyticsCardRule(verticalPadding: 8.0),
              Row(
                children: [
                  Icon(
                    LucideIcons.calendarClock,
                    size: 12.0,
                    color: colors.faint,
                  ),
                  const SizedBox(width: 5.0),
                  Text(
                    'Target disesuaikan ${archive.adjustmentCount}×',
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Durasi baca dalam bentuk paling ringkas yang tetap informatif.
  ///
  /// Kurang dari satu jam → menit ("42 mnt"); selebihnya jam dengan satu
  /// desimal ("3,5 jam"). Nol ditulis "—" supaya tak terlihat seperti data
  /// yang gagal dimuat.
  /// Durasi ringkas untuk kartu: "45 mnt" atau "12,5 jam".
  ///
  /// Jam & menit dibaca dari objek durasi server; klien tidak membagi detik
  /// sendiri.
  static String _formatDuration(ReadingDuration duration) {
    if (duration.isEmpty) return '—';
    if (duration.minutes < 60) return '${duration.minutes} mnt';
    return '${duration.hours.toStringAsFixed(1).replaceAll('.', ',')} jam';
  }
}

import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/utils/reading_duration.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/khatam_archive.dart';

/// Satu angka ringkas di dalam grid metrik ringkasan arsip.
class KhatamSummaryMetric {
  final IconData icon;
  final String label;
  final String value;

  const KhatamSummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
  });
}

/// Jam dan menit diringkas menjadi bentuk paling pendek yang tetap jujur:
/// "2 jam", "45 menit", atau "1 jam 20 menit". Nol menit tidak ditulis.
///
/// Dipakai juga oleh teks bagikan ringkasan, supaya angka yang dibagikan
/// sama bentuknya dengan angka yang tampil di layar.
String formatKhatamDuration(int hours, int minutes) {
  if (hours == 0) return '$minutes menit';
  if (minutes == 0) return '$hours jam';
  return '$hours jam $minutes menit';
}

/// Versi [formatKhatamDuration] yang membaca **objek durasi server**.
///
/// `hours` pada contract hanya 1 desimal, jadi untuk bentuk "X jam Y menit"
/// jamnya diambil dari pembagian `minutes` server — bukan dari `hours`, yang
/// akan membulatkan 25 menit menjadi 0,4 jam. Tidak ada konversi detik→menit
/// di sini: [ReadingDuration.minutes] sudah dihitung backend.
String formatReadingDurationVerbose(ReadingDuration duration) {
  if (duration.minutes <= 0) return '0 menit';
  final hours = duration.minutes ~/ 60;
  final minutes = duration.minutes % 60;
  return formatKhatamDuration(hours, minutes);
}

/// Versi terlokalisasi dari [formatKhatamDuration].
String formatKhatamDurationLocalized(
  BuildContext context,
  int hours,
  int minutes,
) {
  final l10n = context.l10n;
  if (hours == 0) return l10n.khatamDurationMinutesOnly(minutes);
  if (minutes == 0) return l10n.khatamDurationHoursOnly(hours);
  return l10n.khatamDurationHoursMinutes(hours, minutes);
}

/// Versi terlokalisasi dari [formatReadingDurationVerbose].
String formatReadingDurationVerboseLocalized(
  BuildContext context,
  ReadingDuration duration,
) {
  if (duration.minutes <= 0) {
    return context.l10n.khatamDurationMinutesOnly(0);
  }
  final hours = duration.minutes ~/ 60;
  final minutes = duration.minutes % 60;
  return formatKhatamDurationLocalized(context, hours, minutes);
}

/// Satu kartu ringkasan arsip: tanggal, durasi, seluruh angka, dan titik mulai.
///
/// Semuanya dalam **satu permukaan**. Dua kartu terpisah (pembuka + rincian)
/// membuat halaman terasa terpotong padahal isinya satu cerita yang sama:
/// perjalanan ini berapa lama, isinya apa, dan mulai dari mana.
///
/// Angka disajikan sebagai grid metrik — nilai tebal di atas, label kecil di
/// bawah, dipisah garis rambut — bukan baris label/nilai. Sebelumnya tiap angka
/// menempati satu baris penuh ("Halaman dibaca ……… 604"), sehingga sepuluh
/// angka menghasilkan sepuluh baris teks yang harus dibaca satu per satu.
class KhatamArchiveHeroCard extends StatelessWidget {
  const KhatamArchiveHeroCard({
    super.key,
    required this.archive,
    required this.dateRange,
    required this.primaryValue,
    required this.primaryUnit,
    required this.startPositionLabel,
    this.extraMetrics = const [],
  });

  final KhatamArchive archive;
  final String dateRange;
  final String primaryValue;
  final String primaryUnit;

  /// Posisi awal siap tampil, mis. "Halaman 514 · Al-Fatihah:24 · Juz 26".
  final String startPositionLabel;

  /// Metrik tambahan dari `KhatamArchiveTotals` (rata-rata sesi, dst), sudah
  /// dalam bentuk siap tampil supaya kartu ini tidak perlu tahu soal totals.
  final List<KhatamSummaryMetric> extraMetrics;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final metrics = <KhatamSummaryMetric>[
      KhatamSummaryMetric(
        icon: Icons.menu_book_outlined,
        label: l10n.khatamArchivePagesReadLabel,
        value: '${archive.pagesRead}',
      ),
      KhatamSummaryMetric(
        icon: Icons.schedule_outlined,
        label: l10n.khatamLabelReadingTime,
        value: formatReadingDurationVerboseLocalized(
          context,
          archive.totalReading,
        ),
      ),
      ...extraMetrics,
    ];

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
            dateRange,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.2,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 5.0),

          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                primaryValue,
                style: typography.fontVoice.copyWith(
                  fontSize: 42.0,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                  height: 1.0,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(width: 8.0),
              Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Text(
                  primaryUnit,
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.w400,
                    fontSize: 15.0,
                  ),
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10.0),
            child: QfCardDivider(),
          ),

          KhatamMetricGrid(metrics: metrics),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10.0),
            child: QfCardDivider(),
          ),

          Text(
            l10n.khatamArchiveStartPointLabel,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.2,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 3.0),
          Text(
            startPositionLabel,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 13.0,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 4.0),
          Text(
            _sourceCaption(context, archive),
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.0,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Satu kalimat tentang asal titik mulai, termasuk penyesuaian jadwal bila
  /// angkanya diketahui. Arsip lama (`adjustmentCount == null`) tidak diberi
  /// angka palsu — hanya sumbernya yang ditulis.
  static String _sourceCaption(BuildContext context, KhatamArchive archive) {
    final l10n = context.l10n;
    final source = switch (archive.startSource.toLowerCase()) {
      'manual' => l10n.khatamSourceManual,
      'estimated' || 'estimate' => l10n.khatamSourceEstimated,
      _ => archive.startSource,
    };

    final adjustments = archive.adjustmentCount;
    if (adjustments == null) return source;
    if (adjustments == 0) return l10n.khatamSourceNoAdjustments(source);
    return l10n.khatamSourceWithAdjustments(source, adjustments);
  }
}

/// Grid metrik dua kolom dengan pembagi rambut antar-sel.
///
/// Pembagi membuat angka-angka terbaca sebagai satu tabel yang tenang, bukan
/// sekumpulan teks yang melayang tanpa ikatan.
class KhatamMetricGrid extends StatelessWidget {
  const KhatamMetricGrid({super.key, required this.metrics});

  final List<KhatamSummaryMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < metrics.length; i += 2) {
      final left = metrics[i];
      final right = i + 1 < metrics.length ? metrics[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _MetricCell(metric: left)),
              if (right == null)
                const Spacer()
              else ...[
                const _VerticalRule(),
                Expanded(child: _MetricCell(metric: right)),
              ],
            ],
          ),
        ),
      );
      if (i + 2 < metrics.length) rows.add(const _HorizontalRule());
    }

    return Column(children: rows);
  }
}

/// Satu sel metrik: nilai tebal di atas, label kecil di bawah.
class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.metric});

  final KhatamSummaryMetric metric;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            metric.value,
            style: typography.body.copyWith(
              color: colors.ink,
              // w500, bukan w700: angka boleh tenang. Yang membuatnya terbaca
              // sebagai nilai adalah ukurannya, bukan ketebalannya.
              fontWeight: FontWeight.w500,
              fontSize: 15.0,
              height: 1.2,
              letterSpacing: -0.1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 1.0),
          Text(
            metric.label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 11.0,
              height: 1.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _HorizontalRule extends StatelessWidget {
  const _HorizontalRule();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1.0, color: context.colors.edgeSoft);
  }
}

class _VerticalRule extends StatelessWidget {
  const _VerticalRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.0,
      margin: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      color: context.colors.edgeSoft,
    );
  }
}

/// Judul sekseksi ringkasan — memakai `QfSectionLabel` agar seragam dengan
/// halaman Statistik dan Pengaturan.
class KhatamSummarySectionLabel extends StatelessWidget {
  final String text;

  /// Keterangan kecil di kanan label, mis. jumlah hari pada daftar riwayat.
  final Widget? trailing;

  const KhatamSummarySectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) =>
      QfSectionLabel(text, trailing: trailing);
}

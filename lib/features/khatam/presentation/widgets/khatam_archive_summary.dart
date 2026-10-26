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
/// Bentuk "X jam Y menit" butuh jam **bulat** dan sisa menit, yang tidak bisa
/// diambil dari [ReadingDuration.hours] (contract membulatkannya ke 1 desimal:
/// 25 menit menjadi `0,4`). Nilai itu juga tidak bisa diturunkan dari
/// [ReadingDuration.minutes] karena `minutes` sudah dibulatkan duluan —
/// 59 detik tampil `1 menit`, sehingga sisa menitnya ikut meleset.
///
/// Karena itu pemecahannya memakai [ReadingDuration.seconds]: satu-satunya
/// satuan yang tidak pernah dibulatkan server. Ini bukan menghitung ulang
/// durasi, melainkan memecah satu total yang sudah benar menjadi dua satuan
/// tampilan — 45000 detik tetap tampil "12 jam 30 menit".
String formatReadingDurationVerbose(ReadingDuration duration) {
  if (duration.isNotEmpty == false) return '0 menit';
  final hours = duration.seconds ~/ 3600;
  final minutes = (duration.seconds % 3600) ~/ 60;
  // Durasi sub-menit tetap jujur sebagai "<1 menit", bukan "0 menit".
  if (hours == 0 && minutes == 0) return '<1 menit';
  return formatKhatamDuration(hours, minutes);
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

    final metrics = <KhatamSummaryMetric>[
      KhatamSummaryMetric(
        icon: Icons.menu_book_outlined,
        label: 'Halaman dibaca',
        value: '${archive.pagesRead}',
      ),
      KhatamSummaryMetric(
        icon: Icons.schedule_outlined,
        label: 'Waktu baca',
        value: formatReadingDurationVerbose(archive.totalReading),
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
          // ── Konteks: rentang tanggal ─────────────────────────────────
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

          // ── Durasi sebagai fokus tunggal ─────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                primaryValue,
                style: typography.fontVoice.copyWith(
                  fontSize: 42.0,
                  // Satu-satunya elemen tebal di kartu ini. Huruf suara sudah
                  // punya karakter kuat, jadi w600 cukup — bold penuh membuat
                  // kartu terasa berat.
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

          // ── Seluruh angka dalam grid ─────────────────────────────────
          KhatamMetricGrid(metrics: metrics),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10.0),
            child: QfCardDivider(),
          ),

          // ── Titik mulai ──────────────────────────────────────────────
          // Dibaca sebagai keterangan, bukan angka: isinya gabungan halaman +
          // surah + juz yang tidak pas bila dipaksa jadi sel grid.
          Text(
            'Titik mulai',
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

          // Asal-usul titik mulai: satu baris tenang, bukan dua sel grid.
          // "manual" dan "estimated" dibaca manusia, bukan diteruskan mentah.
          const SizedBox(height: 4.0),
          Text(
            _sourceCaption(archive),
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
  static String _sourceCaption(KhatamArchive archive) {
    final source = switch (archive.startSource.toLowerCase()) {
      'manual' => 'Ditentukan sendiri',
      'estimated' || 'estimate' => 'Diperkirakan dari posisi terakhir',
      _ => archive.startSource,
    };

    final adjustments = archive.adjustmentCount;
    if (adjustments == null) return source;
    if (adjustments == 0) return '$source · tanpa penyesuaian';
    return '$source · $adjustments kali penyesuaian';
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

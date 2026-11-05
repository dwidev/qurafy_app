import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Shell kartu tunggal untuk seluruh halaman Statistik.
///
/// Halaman arsip khatam memakai satu bahasa kartu: permukaan putih, sudut 20,
/// border rambut `edgeSoft`, dan bayangan tipis. Halaman ini mengikuti aturan
/// yang sama lewat `QfSurfaceCard` — bukan `Container` yang di-dekorasi ulang
/// di tiap widget — supaya keempat tab terbaca sebagai satu keluarga dan
/// penyesuaian gaya cukup dilakukan di satu tempat.
///
/// Padding vertikal sengaja sedikit lebih rapat di bawah (15/14) mengikuti
/// kartu arsip: judul kartu menempel ke isinya, sehingga sisa ruang di bawah
/// terasa sebagai penutup, bukan celah.
class AnalyticsSectionCard extends StatelessWidget {
  const AnalyticsSectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16.0, 15.0, 16.0, 14.0),
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return QfSurfaceCard(
      radius: 20.0,
      padding: padding,
      onTap: onTap,
      child: child,
    );
  }
}

/// Satu angka pada [AnalyticsMetricGrid].
class AnalyticsMetric {
  const AnalyticsMetric({required this.label, required this.value});

  /// Label kecil di bawah angka, mis. "Halaman dibaca".
  final String label;

  /// Nilai yang sudah diformat, mis. "604" atau "4,3 jam".
  final String value;
}

/// Grid metrik dua kolom dengan pembagi rambut antar-sel.
///
/// Sama persis dengan grid pada halaman arsip khatam: nilai di atas (w500),
/// label di bawah (11px muted), dipisah garis 1px `edgeSoft`. Tujuan grid ini
/// bukan memampatkan informasi, melainkan membuat sekumpulan angka terbaca
/// sebagai satu tabel yang tenang — bukan tumpukan teks yang melayang.
class AnalyticsMetricGrid extends StatelessWidget {
  const AnalyticsMetricGrid({super.key, required this.metrics});

  final List<AnalyticsMetric> metrics;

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
              // Sisa ganjil dibiarkan kosong di kanan, bukan direntangkan —
              // supaya angka terakhir tetap rata kiri seperti sel lainnya.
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

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.metric});

  final AnalyticsMetric metric;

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
              // w500, bukan tebal penuh: angka boleh tenang. Yang membuatnya
              // terbaca sebagai nilai adalah ukuran dan posisinya.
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

/// Judul di dalam kartu: 15px w500 dengan keterangan 12.5px di bawahnya.
///
/// Dipakai semua kartu Statistik agar hierarki tiap kartu identik — judul
/// selalu lebih tegas dari keterangannya, dan keterangan tidak pernah
/// bersaing dengan angka.
class AnalyticsCardHeading extends StatelessWidget {
  const AnalyticsCardHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;

  /// Nilai ringkas di kanan judul, mis. total menit pada kartu grafik.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: typography.body.copyWith(
            fontSize: 15.0,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.2,
            color: colors.ink,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2.0),
          Text(
            subtitle!,
            style: typography.body.copyWith(
              fontSize: 12.5,
              height: 1.45,
              color: colors.muted,
            ),
          ),
        ],
      ],
    );

    if (trailing == null) return heading;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: heading),
        const SizedBox(width: QurafySpacing.space3),
        trailing!,
      ],
    );
  }
}

/// Garis pemisah rambut di dalam kartu.
class AnalyticsCardRule extends StatelessWidget {
  const AnalyticsCardRule({super.key, this.verticalPadding = 10.0});

  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: Container(height: 1.0, color: context.colors.edgeSoft),
    );
  }
}

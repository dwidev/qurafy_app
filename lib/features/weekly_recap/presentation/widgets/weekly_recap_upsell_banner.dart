import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../../home/presentation/widgets/home_card.dart';

/// Kartu pengenalan Rekap Pekan untuk pengguna **Free** di Home.
///
/// ## Tujuan
///
/// Berbeda dari [WeeklyRecapBanner] (laporan sungguhan untuk Pro), kartu ini
/// hanya menyampaikan dua hal: fitur rekap pekan itu **ada**, dan ia bagian
/// dari Qurafy Pro. Ia tidak menampilkan data apa pun — karena data rekapnya
/// memang belum boleh dilihat pengguna Free.
///
/// Tampil **setiap hari** (bukan hanya Senin) supaya pengguna Free tetap sadar
/// fiturnya ada dan terdorong naik paket. Ajakan dibuat tenang, bukan paksaan:
/// satu kalimat manfaat, tanpa ancaman kehilangan.
///
/// Tidak ada tombol atau tautan CTA di kaki kartu. Dulu ada baris "Lihat Paket
/// Pro" di bawah grafik, tetapi ia mengulang badge PRO di kanan atas dan
/// membuat kartu punya dua pintu yang menuju tempat yang sama. Sekarang satu
/// pintu saja: seluruh permukaan kartu.
///
/// Memakai [HomeCard] agar menyatu dengan kartu dashboard lain: putih, garis
/// tepi tipis, tanpa bayangan. Seluruh kartu dapat diketuk untuk membuka
/// paywall — tidak ada tombol terpisah.
class WeeklyRecapUpsellBanner extends StatelessWidget {
  final VoidCallback onDismiss;
  final VoidCallback onTapUpgrade;

  const WeeklyRecapUpsellBanner({
    super.key,
    required this.onDismiss,
    required this.onTapUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return HomeCard(
      onTap: onTapUpgrade,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Label + badge + tutup ─────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.recapBannerTitle,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.0,
                  ),
                ),
              ),
              const QfProBadge(size: 9.0),
              const SizedBox(width: QurafySpacing.space2),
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
          Text(
            l10n.recapUpsellSubtitle,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // ── Grafik contoh (dummy) ─────────────────────────────────────
          // Bukan data sungguhan — hanya bentuk pekan agar pengguna
          // membayangkan laporannya. Data asli hanya muncul untuk Pro.
          const _DummyDayBars(),
        ],
      ),
    );
  }
}

/// Tujuh batang **contoh** — bukan data asli.
///
/// Bentuknya meniru grafik [WeeklyRecapBanner] agar pengguna Free membayangkan
/// seperti apa laporan pekannya. Tinggi tiap batang sudah ditentukan (pola yang
/// terasa alami), dan seluruh baris diwarnai gradasi yang sama persis dengan
/// laporan sungguhan — cukup menggoda, tanpa membeberkan data apa pun.
///
/// "Sama persis" itu bukan basa-basi: versi sebelumnya memakai dua stop
/// (`accent` 40% → 72%) sementara laporan asli memakai tiga stop yang berakhir
/// di `accentDeep`. Akibatnya batang contoh tampak lebih pucat dan rata, dan
/// pengguna Free melihat gradasi yang tidak akan pernah ia dapat. Kedua gradient
/// harus diubah bersama; kalau salah satu disetel, yang lain ikut.
class _DummyDayBars extends StatelessWidget {
  const _DummyDayBars();

  /// Pola tinggi batang (fraksi 0–1) yang terlihat seperti pekan membaca biasa:
  /// dua hari ramai, tengah pekan menurun, akhir pekan naik lagi.
  static const List<double> _heights = [0.5, 0.85, 0.35, 0.2, 0.6, 0.75, 1.0];

  static const double _minHeight = 6.0;
  static const double _maxHeight = 34.0;
  static const double _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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
          for (var i = 0; i < _heights.length; i++) ...[
            if (i > 0) const SizedBox(width: _gap),
            Expanded(
              child: Container(
                height: _minHeight + (_maxHeight - _minHeight) * _heights[i],
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: bars,
    );
  }
}

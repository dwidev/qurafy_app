import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import '../../text/share_card_brand.dart';
import '../../text/share_card_domain_label.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Hilal": bidang gelap dengan bulan sabit padat di sudut kanan atas,
/// isi rata kiri dengan satu batang aksen di samping angka.
///
/// Sabit digambar sebagai bentuk isi tanpa garis tepi — dua lingkaran yang
/// saling menutup — supaya terasa sebagai bentuk grafis, bukan ikon.
class ShareCardSessionHilalCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;
  final bool transparent;

  const ShareCardSessionHilalCard({
    super.key,
    required this.data,
    required this.darkBackdrop,
    required this.hasGradient,
    this.transparent = false,
  });

  @override
  Widget build(BuildContext context) {
    final v = ShareCardSessionView.of(
      context,
      data: data,
      style: ShareCardSessionStyle.hilal,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    );

    return Container(
      decoration: transparent
          ? null
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [v.colors.planSurfaceStart, v.colors.planSurfaceEnd],
              ),
            ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, -1.0),
                  radius: 0.95,
                  colors: [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: v.compact ? 18.0 : 20.0,
            right: v.compact ? -98.0 : -10.0,
            child: CustomPaint(
              size: Size.square(v.compact ? 136.0 : 168.0),
              painter: _MoonPainter(
                color: Colors.white.withValues(alpha: 0.90),
              ),
            ),
          ),
          Padding(
            padding: ShareCardSessionView.padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        data.dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: v.typography.caption.copyWith(
                          fontSize: 9.5,
                          color: v.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    ShareCardDomainLabel(color: v.muted),
                  ],
                ),
                const Spacer(),
                ShareCardSessionPlanLabel(
                  text: v.planText,
                  color: v.muted,
                  align: TextAlign.start,
                ),
                const SizedBox(height: 3.0),
                ShareCardSessionMetaLine(
                  dayText: v.dayText,
                  streakText: v.streakText,
                  color: v.muted,
                ),
                SizedBox(height: v.compact ? 10.0 : 18.0),
                if (data.surahNameArabic.isNotEmpty)
                  ShareCardSessionSurahTitle(
                    text: data.surahNameArabic,
                    size: v.compact ? 26.0 : 34.0,
                    color: v.ink,
                    align: TextAlign.start,
                  ),
                if (data.sessionRange.isNotEmpty) ...[
                  const SizedBox(height: 4.0),
                  ShareCardSessionRange(
                    text: data.sessionRange,
                    color: v.muted,
                    align: TextAlign.start,
                  ),
                ],
                SizedBox(height: v.compact ? 14.0 : 24.0),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 2.0,
                      height: v.compact ? 38.0 : 52.0,
                      margin: const EdgeInsets.only(right: 14.0, bottom: 8.0),
                      color: v.colors.accent,
                    ),
                    ShareCardSessionHeadline(
                      value: v.primary.value,
                      size: v.compact ? 46.0 : 64.0,
                      color: v.ink,
                    ),
                    const SizedBox(width: 6.0),
                    ShareCardSessionHeadlineUnit(
                      label: v.primary.label,
                      color: v.muted,
                    ),
                  ],
                ),
                if (v.rest.isNotEmpty) ...[
                  const SizedBox(height: 14.0),
                  Container(height: 1.0, color: v.lineColor),
                  const SizedBox(height: 12.0),
                  Row(
                    children: [
                      for (final stat in v.rest)
                        Expanded(
                          child: ShareCardSessionStatColumn(
                            stat: stat,
                            color: v.ink,
                            labelColor: v.muted,
                          ),
                        ),
                    ],
                  ),
                ],
                const Spacer(),
                Row(
                  children: [
                    ShareCardBrand(color: v.brandColor),
                    const Spacer(),
                    if (v.showsSource)
                      Flexible(
                        child: ShareCardSessionSourceLine(
                          text: data.sourceLabel,
                          color: v.muted,
                          align: TextAlign.end,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bulan sabit isi: lingkaran besar dikurangi lingkaran seukuran yang digeser
/// ke kanan atas. Sisa bentuknya adalah sabit berdaging dengan punggung di kiri
/// bawah, dikelilingi bintik bintang kecil.
class _MoonPainter extends CustomPainter {
  final Color color;

  const _MoonPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final center = Offset(side * 0.50, side * 0.50);
    final radius = side * 0.46;

    final outer = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final cut = Path()
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(side * 0.24, -side * 0.16),
          radius: radius,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, cut);

    canvas.drawPath(crescent, Paint()..color = color);

    const stars = <(double, double, double, double)>[
      (-0.05, 0.24, 0.011, 0.55),
      (-0.17, 0.50, 0.008, 0.35),
      (-0.04, 0.74, 0.013, 0.50),
      (-0.10, 0.92, 0.009, 0.38),
      (-0.28, 0.38, 0.007, 0.30),
      (-0.30, 0.66, 0.008, 0.32),
    ];
    for (final (dx, dy, radiusFactor, alpha) in stars) {
      canvas.drawCircle(
        center + Offset(dx * side, dy * side),
        radiusFactor * side,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MoonPainter oldDelegate) =>
      oldDelegate.color != color;
}

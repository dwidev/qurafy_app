import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Pola bintang segi delapan berulang untuk kepala kartu "geometri".
class ShareCardStarPatternPainter extends CustomPainter {
  final Color color;

  const ShareCardStarPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    const step = 30.0;
    const outer = 8.0;
    const inner = 3.4;

    for (var row = 0; row * step < size.height + step; row++) {
      for (var col = 0; col * step < size.width + step; col++) {
        final center = Offset(
          col * step + (row.isEven ? step / 2 : 0),
          row * step,
        );
        final path = Path();
        for (var i = 0; i < 16; i++) {
          final radius = i.isEven ? outer : inner;
          final angle = (math.pi / 8) * i - math.pi / 2;
          final point =
              center + Offset(math.cos(angle), math.sin(angle)) * radius;
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant ShareCardStarPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Gaya "geometri": kepala kartu bermotif bintang, tubuh putih bersih.
class ShareCardGeometriCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;

  const ShareCardGeometriCard({
    super.key,
    required this.data,
    required this.subject,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      color: colors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            SizedBox(
              height: constraints.maxHeight * 0.245,
              child: Stack(
                children: [
                  Positioned.fill(child: Container(color: colors.accentDeep)),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: ShareCardStarPatternPainter(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                  Center(
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        data.surahNameArabic,
                        style: typography.arabic.copyWith(
                          fontSize: 26.0,
                          height: 1.6,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 20.0),
                child: Column(
                  children: [
                    ShareCardSurahLabel(
                      subject: subject,
                      data: data,
                      style: typography.caption.copyWith(
                        fontSize: 10.0,
                        color: colors.muted,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ShareCardArabicText(
                            text: data.arabicText,
                            color: colors.ink,
                            size: 19.0,
                          ),
                          const SizedBox(height: 14.0),
                          ShareCardBodyText(data: data, textColor: colors.body),
                        ],
                      ),
                    ),
                    ShareCardFooter(
                      sourceColor: colors.faint,
                      brandColor: colors.ink,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

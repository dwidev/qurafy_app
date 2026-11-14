import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Gaya "cahaya": permukaan putih dengan pendaran zamrud lembut dari atas dan
/// tiga busur tipis yang meniru siluet kubah. Bingkai nyaris hilang, jadi
/// kemewahannya datang dari cahaya dan ruang, bukan garis tebal.
class ShareCardCahayaCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool transparent;
  final bool onPhoto;

  const ShareCardCahayaCard({
    super.key,
    required this.data,
    required this.subject,
    this.transparent = false,
    this.onPhoto = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final paper = !transparent && !onPhoto;
    final ink = onPhoto ? Colors.white : colors.ink;

    return Container(
      color: paper ? colors.surface : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (paper)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.85),
                  radius: 1.05,
                  colors: [Color(0x1F16A34A), Color(0x0016A34A)],
                  stops: [0.0, 0.7],
                ),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CahayaArcsPainter(
                  color: colors.accent.withValues(alpha: paper ? 0.14 : 0.12),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24.0, 26.0, 24.0, 20.0),
              decoration: BoxDecoration(
                border: Border.all(
                  color: ink.withValues(alpha: 0.10),
                  width: 0.8,
                ),
                borderRadius: BorderRadius.circular(2.0),
              ),
              child: Column(
                children: [
                  ShareCardSurahLabel(
                    subject: subject,
                    data: data,
                    style: typography.caption.copyWith(
                      fontSize: 9.5,
                      color: onPhoto ? Colors.white70 : colors.muted,
                      letterSpacing: 1.4,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShareCardArabicText(
                          text: data.arabicText,
                          color: ink,
                          size: 22.0,
                        ),
                        const SizedBox(height: 20.0),
                        Container(
                          width: 34.0,
                          height: 1.0,
                          color: colors.accent.withValues(alpha: 0.55),
                        ),
                        const SizedBox(height: 20.0),
                        ShareCardBodyText(
                          data: data,
                          textColor: onPhoto ? Colors.white70 : colors.muted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Text(
                    '${data.surahNumber}:${data.verseLabel}',
                    style: typography.caption.copyWith(
                      fontSize: 8.5,
                      color: onPhoto ? Colors.white54 : colors.faint,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  ShareCardFooter(
                    sourceColor: onPhoto ? Colors.white54 : colors.faint,
                    brandColor: ink,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiga busur konsentris dari puncak kartu — siluet kubah yang samar.
class _CahayaArcsPainter extends CustomPainter {
  final Color color;

  const _CahayaArcsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final center = Offset(size.width / 2.0, -size.height * 0.55);

    for (final radius in [
      size.height * 0.62,
      size.height * 0.74,
      size.height * 0.86,
    ]) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        math.pi * 0.08,
        math.pi * 0.84,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CahayaArcsPainter oldDelegate) =>
      oldDelegate.color != color;
}

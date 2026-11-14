import 'package:flutter/material.dart';

import '../../../../domain/utils/share_card_arabic_number.dart';
import '../../../share_card_data.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Sinar": bidang gelap berbingkai garis rambut dengan angka capaian
/// utama sebagai tanda air — angka Arab besar yang samar di kaki kanan.
///
/// Isi simetris di tengah, tanpa ornamen dekoratif: kemewahannya datang dari
/// bingkai tipis, angka bayangan, dan ruang kosong yang lega.
class ShareCardSessionSinarCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;
  final bool transparent;

  const ShareCardSessionSinarCard({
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
      style: ShareCardSessionStyle.sinar,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    );

    return Container(
      decoration: transparent
          ? null
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [v.colors.planSurfaceStart, v.colors.planSurfaceEnd],
              ),
            ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _GhostNumberPainter(
                text: shareCardArabicNumberLabel(v.primary.value),
                style: v.typography.heading.copyWith(
                  fontSize: 176.0,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  letterSpacing: -2.0,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(9.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: ShareCardSessionView.padding,
            child: Column(
              children: [
                ShareCardSessionHeader(
                  dateLabel: data.dateLabel,
                  brandColor: v.brandColor,
                  color: v.muted,
                ),
                const Spacer(),
                ShareCardSessionPlanLabel(text: v.planText, color: v.muted),
                const SizedBox(height: 6.0),
                ShareCardSessionMetaChips(
                  dayText: v.dayText,
                  streakText: v.streakText,
                  color: v.muted,
                  lineColor: v.lineColor,
                ),
                SizedBox(height: v.compact ? 10.0 : 16.0),
                if (data.surahNameArabic.isNotEmpty)
                  ShareCardSessionSurahTitle(
                    text: data.surahNameArabic,
                    size: v.compact ? 28.0 : 36.0,
                    color: v.ink,
                  ),
                if (data.sessionRange.isNotEmpty) ...[
                  const SizedBox(height: 4.0),
                  ShareCardSessionRange(
                    text: data.sessionRange,
                    color: v.muted,
                  ),
                ],
                SizedBox(height: v.compact ? 12.0 : 20.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ShareCardSessionHeadline(
                      value: v.primary.value,
                      size: v.compact ? 44.0 : 62.0,
                      color: v.ink,
                    ),
                    const SizedBox(width: 6.0),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Text(
                        v.primary.label,
                        style: v.typography.caption.copyWith(
                          fontSize: 10.5,
                          color: v.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                if (v.rest.isNotEmpty) ...[
                  SizedBox(height: v.compact ? 10.0 : 16.0),
                  Container(width: 24.0, height: 1.0, color: v.colors.accent),
                  SizedBox(height: v.compact ? 10.0 : 14.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < v.rest.length; i++) ...[
                        if (i > 0)
                          Container(
                            width: 1.0,
                            height: 26.0,
                            margin: const EdgeInsets.symmetric(
                              horizontal: 18.0,
                            ),
                            color: v.lineColor,
                          ),
                        Flexible(
                          child: Column(
                            children: [
                              Text(
                                v.rest[i].value,
                                style: v.typography.heading.copyWith(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w600,
                                  color: v.ink,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                v.rest[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: v.typography.caption.copyWith(
                                  fontSize: 9.5,
                                  color: v.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const Spacer(),
                if (v.showsSource)
                  ShareCardSessionSourceLine(
                    text: data.sourceLabel,
                    color: v.muted,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Angka Arab raksasa sebagai tanda air di kaki kanan kartu.
class _GhostNumberPainter extends CustomPainter {
  final String text;
  final TextStyle style;

  const _GhostNumberPainter({required this.text, required this.style});

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      Offset(
        size.width - painter.width + 4.0,
        size.height - painter.height + 44.0,
      ),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant _GhostNumberPainter oldDelegate) =>
      oldDelegate.text != text || oldDelegate.style != style;
}

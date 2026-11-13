import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import '../../paint/share_card_dome_backdrop_painter.dart';
import '../../share_card_scope.dart';
import '../../text/share_card_brand.dart';
import '../../text/share_card_domain_label.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Ornamen": kubah mihrab sebagai latar, logo menyatu di kaki kubah.
class ShareCardSessionOrnamenCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionOrnamenCard({
    super.key,
    required this.data,
    required this.darkBackdrop,
    required this.hasGradient,
  });

  @override
  Widget build(BuildContext context) {
    final v = ShareCardSessionView.of(
      context,
      data: data,
      style: ShareCardSessionStyle.ornamen,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    );

    return Container(
      color: v.colors.paper,
      padding: ShareCardSessionView.padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const baseGap = 30.0;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: ShareCardDomeBackdropPainter(
                      baseInset: baseGap,
                      fillTop: v.colors.accentSoft,
                      fillBottom: v.colors.accentFaint,
                      borderColor: v.colors.accent.withValues(alpha: 0.30),
                      innerLineColor: v.colors.accent.withValues(alpha: 0.16),
                    ),
                  ),
                ),
              ),
              if (ShareCardCanvasScope.showsWatermark(context))
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: baseGap - 8.0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      color: v.colors.accentFaint,
                      child: ShareCardBrand(color: v.brandColor),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(
                  bottom: baseGap + (v.compact ? 6.0 : 18.0),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Spacer(),
                        ShareCardDomainLabel(color: v.muted),
                      ],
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
                    const SizedBox(height: 16.0),
                    if (data.surahNameArabic.isNotEmpty)
                      ShareCardSessionSurahTitle(
                        text: data.surahNameArabic,
                        size: 30.0,
                        color: v.ink,
                      ),
                    if (data.sessionRange.isNotEmpty) ...[
                      const SizedBox(height: 4.0),
                      ShareCardSessionRange(
                        text: data.sessionRange,
                        color: v.muted,
                      ),
                    ],
                    SizedBox(height: v.compact ? 8.0 : 16.0),
                    ShareCardSessionOrnament(
                      lineColor: v.lineColor,
                      accentColor: v.colors.accent,
                      dotColor: v.colors.accentDeep,
                    ),
                    SizedBox(height: v.compact ? 8.0 : 16.0),
                    ShareCardSessionHeadline(
                      value: v.primary.value,
                      size: v.compact ? 44.0 : 54.0,
                      color: v.ink,
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      v.primary.label,
                      style: v.typography.body.copyWith(
                        fontSize: 12.0,
                        color: v.muted,
                      ),
                    ),
                    const SizedBox(height: 14.0),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 24.0,
                      runSpacing: 4.0,
                      children: [
                        for (final stat in v.rest)
                          Text(
                            '${stat.value} ${stat.label}',
                            style: v.typography.caption.copyWith(
                              fontSize: 10.5,
                              color: v.muted,
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

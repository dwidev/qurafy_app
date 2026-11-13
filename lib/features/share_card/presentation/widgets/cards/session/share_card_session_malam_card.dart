import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import '../../paint/share_card_starfield_painter.dart';
import '../../text/share_card_brand.dart';
import '../../text/share_card_domain_label.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Malam": latar gradasi gelap bertabur bintang, isi di tengah.
class ShareCardSessionMalamCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;
  final bool transparent;

  const ShareCardSessionMalamCard({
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
      style: ShareCardSessionStyle.malam,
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
      padding: ShareCardSessionView.padding,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: ShareCardStarfieldPainter(
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
          Column(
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
              SizedBox(height: v.compact ? 8.0 : 16.0),
              if (data.surahNameArabic.isNotEmpty)
                ShareCardSessionSurahTitle(
                  text: data.surahNameArabic,
                  size: 30.0,
                  color: v.ink,
                ),
              if (data.sessionRange.isNotEmpty) ...[
                const SizedBox(height: 4.0),
                ShareCardSessionRange(text: data.sessionRange, color: v.muted),
              ],
              SizedBox(height: v.compact ? 10.0 : 18.0),
              ShareCardSessionOrnament(
                lineColor: v.lineColor,
                accentColor: v.colors.accent,
                dotColor: v.colors.accentDeep,
              ),
              SizedBox(height: v.compact ? 10.0 : 18.0),
              ShareCardSessionHeadline(
                value: v.primary.value,
                size: v.compact ? 46.0 : 56.0,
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
              const SizedBox(height: 16.0),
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
              ShareCardBrand(color: v.brandColor),
            ],
          ),
        ],
      ),
    );
  }
}

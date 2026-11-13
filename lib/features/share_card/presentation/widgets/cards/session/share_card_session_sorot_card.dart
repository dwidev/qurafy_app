import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import '../../text/share_card_brand.dart';
import '../../text/share_card_domain_label.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Sorot": angka capaian paling besar, meta sebagai pil.
class ShareCardSessionSorotCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionSorotCard({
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
      style: ShareCardSessionStyle.sorot,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    );

    return Container(
      color: v.colors.paper,
      padding: ShareCardSessionView.padding,
      child: Column(
        children: [
          Row(
            children: [
              const Spacer(),
              ShareCardDomainLabel(color: v.muted),
            ],
          ),
          ShareCardSessionPlanLabel(text: v.planText, color: v.muted),
          const SizedBox(height: 6.0),
          ShareCardSessionMetaChips(
            dayText: v.dayText,
            streakText: v.streakText,
            color: v.muted,
            lineColor: v.lineColor,
          ),
          const Spacer(),
          if (data.surahNameArabic.isNotEmpty)
            ShareCardSessionSurahTitle(
              text: data.surahNameArabic,
              size: 30.0,
              color: v.ink,
            ),
          if (data.sessionRange.isNotEmpty) ...[
            const SizedBox(height: 3.0),
            ShareCardSessionRange(text: data.sessionRange, color: v.muted),
          ],
          const SizedBox(height: 18.0),
          ShareCardSessionHeadline(
            value: v.primary.value,
            size: 60.0,
            color: v.ink,
          ),
          const SizedBox(height: 4.0),
          Text(
            v.primary.label,
            style: v.typography.body.copyWith(fontSize: 12.0, color: v.muted),
          ),
          const SizedBox(height: 16.0),
          Container(width: 28.0, height: 1.0, color: v.colors.accent),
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
          if (v.showsSource) ...[
            ShareCardSessionSourceLine(text: data.sourceLabel, color: v.muted),
            const SizedBox(height: 8.0),
          ],
          ShareCardBrand(color: v.brandColor),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import '../../text/share_card_brand.dart';
import '../../text/share_card_domain_label.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Tengah": isi bertumpuk di tengah kartu, ornamen sebagai pemisah.
class ShareCardSessionTengahCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionTengahCard({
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
      style: ShareCardSessionStyle.tengah,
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
          const SizedBox(height: 18.0),
          ShareCardSessionHeadline(
            value: v.primary.value,
            size: 56.0,
            color: v.ink,
          ),
          const SizedBox(height: 4.0),
          Text(
            v.primary.label,
            style: v.typography.body.copyWith(fontSize: 12.0, color: v.muted),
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
    );
  }
}

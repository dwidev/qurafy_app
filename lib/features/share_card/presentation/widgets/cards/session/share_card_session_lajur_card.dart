import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Lajur": setiap capaian jadi baris angka di kanan, label di kiri.
class ShareCardSessionLajurCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionLajurCard({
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
      style: ShareCardSessionStyle.lajur,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    );

    return Container(
      color: v.colors.paper,
      padding: ShareCardSessionView.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShareCardSessionHeader(
            dateLabel: data.dateLabel,
            brandColor: v.brandColor,
            color: v.muted,
          ),
          const SizedBox(height: 8.0),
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
          const Spacer(),
          if (data.surahNameArabic.isNotEmpty)
            ShareCardSessionSurahTitle(
              text: data.surahNameArabic,
              size: 24.0,
              color: v.ink,
              align: TextAlign.start,
            ),
          if (data.sessionRange.isNotEmpty) ...[
            const SizedBox(height: 3.0),
            ShareCardSessionRange(
              text: data.sessionRange,
              color: v.muted,
              align: TextAlign.start,
            ),
          ],
          const SizedBox(height: 14.0),
          for (final stat in v.stats) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 3.0),
                    child: Text(
                      stat.label,
                      style: v.typography.body.copyWith(
                        fontSize: 11.0,
                        color: v.muted,
                      ),
                    ),
                  ),
                ),
                Text(
                  stat.value,
                  style: v.typography.heading.copyWith(
                    fontSize: 28.0,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                    color: v.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7.0),
            Container(height: 1.0, color: v.lineColor),
            const SizedBox(height: 7.0),
          ],
          const Spacer(),
          Row(
            children: [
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
    );
  }
}

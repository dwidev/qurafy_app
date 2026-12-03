import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Ringkas": kepala kartu, judul surah, satu angka besar, capaian
/// tambahan di kaki.
class ShareCardSessionRingkasCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionRingkasCard({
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
      style: ShareCardSessionStyle.ringkas,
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
          const SizedBox(height: 12.0),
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
              size: 26.0,
              color: v.ink,
            ),
          if (data.sessionRange.isNotEmpty) ...[
            const SizedBox(height: 4.0),
            ShareCardSessionRange(text: data.sessionRange, color: v.muted),
          ],
          const SizedBox(height: 16.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ShareCardSessionHeadline(
                value: v.primary.value,
                size: 52.0,
                color: v.ink,
              ),
              const SizedBox(width: 6.0),
              Flexible(
                child: ShareCardSessionHeadlineUnit(
                  label: v.primary.label,
                  color: v.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          Container(height: 1.0, color: v.lineColor),
          const SizedBox(height: 12.0),
          if (v.rest.isNotEmpty)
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
          const Spacer(),
          if (v.showsSource)
            ShareCardSessionSourceLine(text: data.sourceLabel, color: v.muted),
        ],
      ),
    );
  }
}

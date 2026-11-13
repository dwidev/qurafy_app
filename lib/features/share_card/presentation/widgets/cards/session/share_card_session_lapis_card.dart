import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Lapis": nama surah Arab raksasa sebagai latar, capaian di depan.
class ShareCardSessionLapisCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionLapisCard({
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
      style: ShareCardSessionStyle.lapis,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    );

    return Container(
      color: v.colors.paper,
      padding: ShareCardSessionView.padding,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (data.surahNameArabic.isNotEmpty)
            Center(
              child: Opacity(
                opacity: 0.10,
                child: Text(
                  data.surahNameArabic,
                  textDirection: TextDirection.rtl,
                  maxLines: 1,
                  style: v.typography.arabic.copyWith(
                    fontSize: 120.0,
                    height: 1.0,
                    color: v.ink,
                  ),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShareCardSessionHeader(
                dateLabel: data.dateLabel,
                brandColor: v.brandColor,
                color: v.muted,
              ),
              const SizedBox(height: 10.0),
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ShareCardSessionHeadline(
                    value: v.primary.value,
                    size: 56.0,
                    color: v.ink,
                  ),
                  const SizedBox(width: 6.0),
                  ShareCardSessionHeadlineUnit(
                    label: v.primary.label,
                    color: v.muted,
                  ),
                ],
              ),
              if (data.sessionRange.isNotEmpty) ...[
                const SizedBox(height: 6.0),
                ShareCardSessionRange(
                  text: data.sessionRange,
                  color: v.muted,
                  align: TextAlign.start,
                ),
              ],
              const SizedBox(height: 16.0),
              Container(width: 26.0, height: 1.0, color: v.colors.accent),
              const SizedBox(height: 14.0),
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
                ShareCardSessionSourceLine(
                  text: data.sourceLabel,
                  color: v.muted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

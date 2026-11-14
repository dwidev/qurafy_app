import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Sahifah": halaman terang dengan satu lempeng gelap berisi capaian.
///
/// Lempeng gradasi Khatam Plan di tengah kartu jadi fokal tunggal — persis
/// bahasa visual kartu target — sehingga susunan ini terasa sebagai kartu Pro,
/// bukan halaman polos berbingkai.
class ShareCardSessionSahifahCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionSahifahCard({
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
      style: ShareCardSessionStyle.sahifah,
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
          SizedBox(height: v.compact ? 10.0 : 16.0),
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
              size: v.compact ? 28.0 : 38.0,
              color: v.ink,
            ),
          if (data.sessionRange.isNotEmpty) ...[
            const SizedBox(height: 5.0),
            ShareCardSessionRange(text: data.sessionRange, color: v.muted),
          ],
          SizedBox(height: v.compact ? 14.0 : 22.0),
          Container(
            padding: EdgeInsets.fromLTRB(
              v.compact ? 16.0 : 20.0,
              v.compact ? 14.0 : 18.0,
              v.compact ? 16.0 : 20.0,
              v.compact ? 14.0 : 18.0,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [v.colors.planSurfaceStart, v.colors.planSurfaceEnd],
              ),
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(color: v.colors.planSurfaceBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 18.0, height: 2.0, color: v.colors.accent),
                SizedBox(height: v.compact ? 8.0 : 12.0),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ShareCardSessionHeadline(
                      value: v.primary.value,
                      size: v.compact ? 38.0 : 50.0,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6.0),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5.0),
                      child: Text(
                        v.primary.label,
                        style: v.typography.caption.copyWith(
                          fontSize: 10.5,
                          color: Colors.white.withValues(alpha: 0.58),
                        ),
                      ),
                    ),
                  ],
                ),
                if (v.rest.isNotEmpty) ...[
                  SizedBox(height: v.compact ? 10.0 : 14.0),
                  Container(
                    height: 1.0,
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                  SizedBox(height: v.compact ? 8.0 : 12.0),
                  Row(
                    children: [
                      for (final stat in v.rest)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stat.value,
                                style: v.typography.heading.copyWith(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                stat.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: v.typography.caption.copyWith(
                                  fontSize: 9.5,
                                  color: Colors.white.withValues(alpha: 0.55),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Spacer(),
          if (v.showsSource)
            ShareCardSessionSourceLine(text: data.sourceLabel, color: v.muted),
        ],
      ),
    );
  }
}

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Pita": angka capaian di dalam pita kaca, latar gradasi gelap.
class ShareCardSessionPitaCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;
  final bool transparent;

  const ShareCardSessionPitaCard({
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
      style: ShareCardSessionStyle.pita,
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
      padding: ShareCardSessionView.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShareCardSessionHeader(
            dateLabel: data.dateLabel,
            brandColor: v.brandColor,
            color: v.muted,
          ),
          const SizedBox(height: 10.0),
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
              size: 26.0,
              color: v.ink,
            ),
          if (data.sessionRange.isNotEmpty) ...[
            const SizedBox(height: 4.0),
            ShareCardSessionRange(text: data.sessionRange, color: v.muted),
          ],
          const SizedBox(height: 16.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(16.0),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14.0, sigmaY: 14.0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 14.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ShareCardSessionHeadline(
                      value: v.primary.value,
                      size: 44.0,
                      color: v.ink,
                    ),
                    const SizedBox(width: 6.0),
                    ShareCardSessionHeadlineUnit(
                      label: v.primary.label,
                      color: v.muted,
                    ),
                  ],
                ),
              ),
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
          if (v.showsSource)
            ShareCardSessionSourceLine(text: data.sourceLabel, color: v.muted),
        ],
      ),
    );
  }
}

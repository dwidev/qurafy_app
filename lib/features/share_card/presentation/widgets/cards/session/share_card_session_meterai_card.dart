import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_session_parts.dart';
import 'share_card_session_view.dart';

/// Susunan "Meterai": komposisi editorial — ringkasan di kiri, angka capaian
/// besar rata kanan, lalu capaian lain di bawah garis rambut.
///
/// Tidak ada cincin atau bingkai: ketenangan datang dari ruang kosong, satu
/// garis pemisah, dan angka yang dibiarkan bicara sendiri.
class ShareCardSessionMeteraiCard extends StatelessWidget {
  final ShareCardSessionData data;
  final bool darkBackdrop;
  final bool hasGradient;

  const ShareCardSessionMeteraiCard({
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
      style: ShareCardSessionStyle.meterai,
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
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    SizedBox(height: v.compact ? 10.0 : 16.0),
                    if (data.surahNameArabic.isNotEmpty)
                      ShareCardSessionSurahTitle(
                        text: data.surahNameArabic,
                        size: v.compact ? 24.0 : 30.0,
                        color: v.ink,
                        align: TextAlign.start,
                      ),
                    if (data.sessionRange.isNotEmpty) ...[
                      const SizedBox(height: 4.0),
                      ShareCardSessionRange(
                        text: data.sessionRange,
                        color: v.muted,
                        align: TextAlign.start,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 18.0),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ShareCardSessionHeadline(
                    value: v.primary.value,
                    size: v.compact ? 52.0 : 68.0,
                    color: v.ink,
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    v.primary.label,
                    style: v.typography.caption.copyWith(
                      fontSize: 10.0,
                      color: v.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: v.compact ? 12.0 : 18.0),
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
            ShareCardSessionSourceLine(
              text: data.sourceLabel,
              color: v.muted,
              align: TextAlign.start,
            ),
        ],
      ),
    );
  }
}

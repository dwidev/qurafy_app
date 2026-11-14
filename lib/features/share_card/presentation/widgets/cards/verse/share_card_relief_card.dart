import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../paint/share_card_relief_ornament_painter.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Latar "relief" — hijau arang, cukup terang supaya ukiran tetap terbaca.
const Color _reliefStart = Color(0xFF27342D);
const Color _reliefEnd = Color(0xFF101815);

/// Gaya "relief": deret bintang delapan (khatam) seperti ubin geometris masjid
/// di atas bidang hijau arang, dengan pusat yang diredupkan tipis supaya ayat
/// tetap jadi fokus.
///
/// Tidak ada bingkai kotak — ornamennya adalah deret bintang itu sendiri, jadi
/// kartu terasa seperti lempengan berukir, bukan kotak bertepi.
class ShareCardReliefCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool transparent;
  final bool onPhoto;

  const ShareCardReliefCard({
    super.key,
    required this.data,
    required this.subject,
    this.transparent = false,
    this.onPhoto = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final white = Colors.white;
    final dark = !transparent && !onPhoto;

    return Container(
      decoration: dark
          ? const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_reliefStart, _reliefEnd],
              ),
            )
          : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: ShareCardReliefOrnamentPainter(
              lineColor: white,
              accentColor: colors.accent.withValues(alpha: dark ? 0.55 : 0.42),
            ),
          ),
          if (dark)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.92,
                  colors: [
                    Color(0x8C000000),
                    Color(0x4D000000),
                    Color(0x00000000),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32.0, 28.0, 32.0, 24.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ShareCardSurahLabel(
                        subject: subject,
                        data: data,
                        style: typography.caption.copyWith(
                          fontSize: 9.5,
                          color: white.withValues(alpha: 0.62),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Text(
                      '${data.surahNumber}:${data.verseLabel}',
                      style: typography.caption.copyWith(
                        fontSize: 8.5,
                        color: white.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Transform.rotate(
                        angle: math.pi / 4.0,
                        child: Container(
                          width: 5.0,
                          height: 5.0,
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(height: 18.0),
                      ShareCardArabicText(
                        text: data.arabicText,
                        color: white,
                        size: 23.0,
                      ),
                      const SizedBox(height: 14.0),
                      Container(
                        width: 20.0,
                        height: 1.0,
                        color: white.withValues(alpha: 0.22),
                      ),
                      const SizedBox(height: 14.0),
                      ShareCardBodyText(
                        data: data,
                        textColor: white.withValues(alpha: 0.82),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16.0),
                ShareCardFooter(
                  sourceColor: white.withValues(alpha: 0.48),
                  brandColor: white,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

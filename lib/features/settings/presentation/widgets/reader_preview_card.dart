import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_ornaments.dart';
import '../../../../core/widgets/reader/qf_tajweed_text.dart';
import '../../domain/entities/user_settings.dart';
import 'reader_preferences_constants.dart';

/// Pratinjau ringan berisi contoh teks ayat dengan preferensi yang sedang
/// dipilih, memakai permukaan kartu form agar menyatu dengan isian di bawahnya.
class ReaderPreviewCard extends StatelessWidget {
  final UserSettings settings;
  final String reciterName;

  const ReaderPreviewCard({
    super.key,
    required this.settings,
    required this.reciterName,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isPageMode =
        settings.readerMode == 'mushaf' || settings.readerMode == 'page';
    final fontTitle = ReaderPreferencesConstants.getFontTitle(
      settings.arabicFontFamily,
    );

    final metaStyle = typography.caption.copyWith(
      color: colors.muted,
      fontSize: 11.5,
    );
    final pageArabicStyle = QurafyTypography.getArabicTextStyle(
      fontFamilyKey: 'scheherazade',
      fontSize: 17.0,
      color: colors.ink,
    );

    return QfSurfaceCard(
      padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pratinjau bacaan',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Text(
                isPageMode
                    ? 'Mushaf'
                    : '$fontTitle · ${settings.arabicFontSize.toInt()} pt',
                style: metaStyle,
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          if (isPageMode)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(color: colors.surface),
              child: CustomPaint(
                foregroundPainter: MushafPageFramePainter(
                  color: colors.accent.withValues(alpha: 0.50),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 8.0,
                  ),
                  child: CustomPaint(
                    painter: _PageRulesPainter(
                      lineHeight: 17.0 * 2.2,
                      color: colors.accent.withValues(alpha: 0.16),
                    ),
                    child: _pageLineText(
                      pageArabicStyle,
                      const [
                        'إِنَّ الَّذِينَ كَفَرُوا سَوَاءٌ عَلَيْهِمْ أَأَنذَرْتَهُمْ أَمْ لَمْ تُنذِرْهُمْ لَا يُؤْمِنُونَ',
                        'خَتَمَ اللَّهُ عَلَىٰ قُلُوبِهِمْ وَعَلَىٰ سَمْعِهِمْ ۖ وَعَلَىٰ أَبْصَارِهِمْ غِشَاوَةٌ ۖ وَلَهُمْ عَذَابٌ عَظِيمٌ',
                        'وَمِنَ النَّاسِ مَن يَقُولُ آمَنَّا بِاللَّهِ وَبِالْيَوْمِ الْآخِرِ وَمَا هُم بِمُؤْمِنِينَ',
                      ],
                      const [6, 7, 8, 9, 10, 11],
                    ),
                  ),
                ),
              ),
            )
          else ...[
            SizedBox(
              width: double.infinity,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: settings.showTajweed
                    ? QfTajweedText(
                        tajweedText: 'بِسۡمِ <rule class=ham_wasl>ٱ</rule>للَّهِ <rule class=ham_wasl>ٱ</rule><rule class=laam_shamsiyah>ل</rule>رَّحۡمَ<rule class=madda_normal>ـٰ</rule>نِ <rule class=ham_wasl>ٱ</rule><rule class=laam_shamsiyah>ل</rule>رَّح<rule class=madda_permissible>ِي</rule>مِ',
                        fallbackText: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        baseStyle: QurafyTypography.getArabicTextStyle(
                          fontFamilyKey: settings.arabicFontFamily,
                          fontSize: settings.arabicFontSize.clamp(22.0, 34.0),
                        ),
                        colors: colors,
                        tajweedColors:
                            Theme.of(context).brightness == Brightness.dark
                            ? TajweedColors.dark
                            : TajweedColors.light,
                        enabled: true,
                      )
                    : Text(
                        'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        textAlign: TextAlign.right,
                        style: QurafyTypography.getArabicTextStyle(
                          fontFamilyKey: settings.arabicFontFamily,
                          fontSize: settings.arabicFontSize.clamp(22.0, 34.0),
                          color: colors.ink,
                        ),
                      ),
              ),
            ),
            if (settings.showTransliteration) ...[
              const SizedBox(height: 6.0),
              Text(
                'Bismillāhir-raḥmānir-raḥīm',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontStyle: FontStyle.italic,
                  fontSize: 12.5,
                ),
              ),
            ],
            if (settings.showTranslation) ...[
              const SizedBox(height: 4.0),
              Text(
                'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  height: 1.5,
                  fontSize: 12.5,
                ),
              ),
            ],
          ],
          const SizedBox(height: 14.0),
          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          const SizedBox(height: 12.0),
          Row(
            children: [
              Icon(
                isPageMode ? LucideIcons.bookOpen : LucideIcons.list,
                size: 14.0,
                color: colors.muted,
              ),
              const SizedBox(width: 6.0),
              Text(isPageMode ? 'Per halaman' : 'Per ayat', style: metaStyle),
              const SizedBox(width: 16.0),
              Icon(LucideIcons.mic, size: 14.0, color: colors.muted),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  reciterName,
                  style: metaStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Teks satu baris berisi beberapa ayat dengan roset nomor di antaranya,
  /// seperti halaman mushaf yang mengalir — bukan satu ayat per baris.
  Widget _pageLineText(
    TextStyle style,
    List<String> verses,
    List<int> numbers,
  ) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < verses.length; i++) {
      spans.add(TextSpan(text: '${verses[i]} '));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _PreviewAyahBadge(number: numbers[i]),
        ),
      );
      spans.add(const TextSpan(text: ' '));
    }

    return Text.rich(
      TextSpan(children: spans),
      style: style,
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
    );
  }
}

/// Garis-garis baris halaman mushaf di belakang teks pratinjau.
class _PageRulesPainter extends CustomPainter {
  final double lineHeight;
  final Color color;

  const _PageRulesPainter({required this.lineHeight, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.8
      ..isAntiAlias = true;
    for (var y = lineHeight; y < size.height; y += lineHeight) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PageRulesPainter oldDelegate) {
    return oldDelegate.lineHeight != lineHeight || oldDelegate.color != color;
  }
}

/// Nomor ayat bergaya roset mushaf (hijau) untuk pratinjau mode halaman.
class _PreviewAyahBadge extends StatelessWidget {
  final int number;

  const _PreviewAyahBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CustomPaint(
      size: const Size(20.0, 20.0),
      painter: AyahRosettePainter(
        fillColor: colors.accentFaint,
        borderColor: colors.accent.withValues(alpha: 0.50),
        innerRingColor: colors.accent.withValues(alpha: 0.30),
        dotColor: colors.accentDeep,
      ),
      child: SizedBox(
        width: 20.0,
        height: 20.0,
        child: Center(
          child: Text(
            mushafArabicDigits(number),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Scheherazade New',
              fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
              fontSize: 8.0,
              fontWeight: FontWeight.w700,
              height: 1.0,
              color: colors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/mushaf_theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_ornaments.dart';
import '../../../../core/widgets/reader/qf_tajweed_text.dart';
import '../../../../features/quran/domain/utils/tajweed_parser.dart';
import '../../domain/entities/user_settings.dart';
import 'reader_preferences_constants.dart';

/// Markup tajwid asli dari data (bentuk `<tajweed class=...>`). Teks yang
/// terlihat diturunkan dari markup ini, jadi pratinjau menampilkan ayat yang
/// sama persis saat tajwid menyala maupun mati.
const _previewBismillahTajweed =
    'بِسۡمِ <tajweed class=ham_wasl>ٱ</tajweed>للَّهِ '
    '<tajweed class=ham_wasl>ٱ</tajweed><tajweed class=laam_shamsiyah>ل</tajweed>'
    'رَّحۡمَ<tajweed class=madda_normal>ـٰ</tajweed>نِ '
    '<tajweed class=ham_wasl>ٱ</tajweed><tajweed class=laam_shamsiyah>ل</tajweed>'
    'رَّح<tajweed class=madda_permissible>ِي</tajweed>مِ';

/// Al-Baqarah 2:2–4 — ayat dengan aturan tajwid berlapis (mad, ikhfa, ghunnah,
/// idgham, qalqalah) supaya pratinjau benar-benar memperlihatkan warna tajwid.
const _previewLines = [
  'ذ<tajweed class=madda_normal>َٲ</tajweed>لِكَ '
      '<tajweed class=ham_wasl>ٱ</tajweed>لْكِتَ'
      '<tajweed class=madda_normal>ـٰ</tajweed>بُ لَا رَيْبَ‌ۛ فِيهِ‌ۛ هُ'
      '<tajweed class=idgham_wo_ghunnah>دًى ل</tajweed>ِّلْمُتَّق'
      '<tajweed class=madda_permissible>ِي</tajweed>نَ',
  'ٱلَّذِينَ يُؤْمِنُونَ بِ<tajweed class=ham_wasl>ٱ</tajweed>لْغَيْبِ '
      'وَيُقِيمُونَ <tajweed class=ham_wasl>ٱ</tajweed>'
      '<tajweed class=laam_shamsiyah>ل</tajweed>صَّلَ'
      '<tajweed class=slnt>و</tajweed><tajweed class=madda_normal>ٲ</tajweed>ةَ '
      'وَمِ<tajweed class=ghunnah>مّ</tajweed>َا رَزَ'
      '<tajweed class=qalaqah>قْ</tajweed>نَ'
      '<tajweed class=madda_normal>ـٰ</tajweed>هُمْ يُ'
      '<tajweed class=ikhafa>نف</tajweed>ِق'
      '<tajweed class=madda_permissible>ُو</tajweed>نَ',
  'وَ<tajweed class=ham_wasl>ٱ</tajweed>لَّذِينَ يُؤْمِنُونَ بِم'
      '<tajweed class=madda_obligatory>َآ</tajweed> أُ'
      '<tajweed class=ikhafa>نز</tajweed>ِلَ إِلَيْكَ وَم'
      '<tajweed class=madda_obligatory>َآ</tajweed> أُ'
      '<tajweed class=ikhafa>نز</tajweed>ِلَ مِ'
      '<tajweed class=ikhafa>ن ق</tajweed>َ'
      '<tajweed class=qalaqah>بْ</tajweed>لِكَ وَبِ'
      '<tajweed class=ham_wasl>ٱ</tajweed>لْأَخِرَةِ هُمْ يُوقِن'
      '<tajweed class=madda_permissible>ُو</tajweed>نَ',
];

/// Pratinjau ringan berisi contoh teks ayat dengan preferensi yang sedang
/// dipilih, memakai permukaan kartu form agar menyatu dengan isian di bawahnya.
class ReaderPreviewCard extends StatelessWidget {
  final UserSettings settings;
  final String reciterName;
  final String? reciterStyle;
  final int? reciterId;

  /// Tema kertas untuk pratinjau mode halaman.
  final MushafTheme mushafTheme;

  const ReaderPreviewCard({
    super.key,
    required this.settings,
    required this.reciterName,
    this.reciterStyle,
    this.reciterId,
    this.mushafTheme = mushafClassicTheme,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isPageMode =
        settings.readerMode == 'mushaf' || settings.readerMode == 'page';
    final fontTitle = ReaderPreferencesConstants.getLocalizedFontTitle(
      context,
      settings.arabicFontFamily,
    );

    final metaStyle = typography.caption.copyWith(
      color: colors.muted,
      fontSize: 11.5,
    );
    final verseArabicStyle = QurafyTypography.getArabicTextStyle(
      fontFamilyKey: settings.arabicFontFamily,
      fontSize: settings.arabicFontSize.clamp(22.0, 34.0),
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
                  context.l10n.settingsReadingPreview,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Text(
                isPageMode
                    ? context.l10n.settingsReaderModeMushaf
                    : context.l10n.settingsPreviewFontMeta(
                        fontTitle,
                        settings.arabicFontSize.toInt(),
                      ),
                style: metaStyle,
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          if (isPageMode)
            mushafTheme.wrap(
              context,
              Builder(
                builder: (context) {
                  final colors = context.colors;
                  final pageArabicStyle = QurafyTypography.getArabicTextStyle(
                    fontFamilyKey: 'scheherazade',
                    fontSize: 17.0,
                    color: colors.ink,
                  );
                  return Container(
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
                            _previewLines,
                            const [2, 3, 4],
                            context: context,
                            showTajweed: settings.showTajweed,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
          else ...[
            SizedBox(
              width: double.infinity,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Text.rich(
                  TextSpan(
                    children: _tajweedSpans(
                      context,
                      _previewBismillahTajweed,
                      verseArabicStyle,
                      colored: settings.showTajweed,
                    ),
                  ),
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: verseArabicStyle,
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
                context.l10n.settingsPreviewBismillahTranslation,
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
              Text(
                isPageMode
                    ? context.l10n.settingsPreviewPerPage
                    : context.l10n.settingsPreviewPerVerse,
                style: metaStyle,
              ),
              const SizedBox(width: 16.0),
              if (reciterId != null) ...[
                ClipOval(
                  child: Image.asset(
                    'assets/images/reciters/$reciterId.jpg',
                    width: 16.0,
                    height: 16.0,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        Icon(LucideIcons.mic, size: 14.0, color: colors.muted),
                  ),
                ),
                const SizedBox(width: 6.0),
              ] else ...[
                Icon(LucideIcons.mic, size: 14.0, color: colors.muted),
                const SizedBox(width: 6.0),
              ],
              Expanded(
                child: Text(
                  (reciterStyle != null && reciterStyle!.isNotEmpty)
                      ? '$reciterName ($reciterStyle)'
                      : reciterName,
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
    List<int> numbers, {
    required BuildContext context,
    required bool showTajweed,
  }) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < verses.length; i++) {
      spans.addAll(
        _tajweedSpans(context, verses[i], style, colored: showTajweed),
      );
      spans.add(const TextSpan(text: ' '));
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

  /// Span satu potong teks tajwid. Teks selalu diturunkan dari markup, jadi
  /// saat [colored] mati pun yang tampil adalah ayat yang sama — hanya tanpa
  /// warna aturan.
  List<InlineSpan> _tajweedSpans(
    BuildContext context,
    String source,
    TextStyle style, {
    required bool colored,
  }) {
    List<TajweedToken> tokens;
    try {
      tokens = TajweedParser.normalize(TajweedParser.parse(source));
    } on TajweedParseException {
      return [TextSpan(text: source, style: style)];
    }

    if (!colored) {
      return [TextSpan(text: tokens.map((token) => token.text).join())];
    }

    final colors = context.colors;
    final tajweedColors = context.tajweedColors;
    return [
      for (final token in tokens)
        TextSpan(
          text: token.text,
          style: style.copyWith(
            color: tajweedColorFor(
              token.rule,
              colors: colors,
              tajweedColors: tajweedColors,
            ),
          ),
        ),
    ];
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

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/params/tafsir_route_params.dart';
import '../../../../core/utils/measure_text.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Ayat, terjemahan, dan pertanyaan pembuka pengguna dalam satu kartu.
///
/// Ayat panjang dipotong dulu supaya kartu konteks tidak menghabiskan layar;
/// tombol "Selengkapnya" hanya muncul saat teksnya benar-benar terpotong.
///
/// Avatar pengguna sengaja tinggal di luar kartu, di bawah kanan, supaya kartu
/// ini tetap terbaca sebagai konteks ayat — bukan balon chat.
class TafsirVerseCard extends StatefulWidget {
  final TafsirRouteParams params;
  final String? question;

  const TafsirVerseCard({super.key, required this.params, this.question});

  @override
  State<TafsirVerseCard> createState() => _TafsirVerseCardState();
}

class _TafsirVerseCardState extends State<TafsirVerseCard> {
  /// Ayat dipotong lebih pendek daripada terjemahan: yang menentukan tinggi
  /// kartu adalah teks Arab, dan terjemahan sudah cukup terbaca dengan tiga
  /// baris.
  static const int _collapsedArabicLines = 2;
  static const int _collapsedTranslationLines = 3;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final params = widget.params;
    final question = widget.question;
    final arabicStyle = QurafyTypography.getArabicTextStyle(
      fontSize: 18.0,
      color: colors.ink,
    );
    final translationStyle = typography.body.copyWith(
      fontSize: 12.0,
      height: 1.6,
      color: colors.muted,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QfSurfaceCard(
          radius: 18.0,
          padding: const EdgeInsets.all(QurafySpacing.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      params.displaySurahName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.copyWith(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                  ),
                  Text(
                    context.l10n.tafsirVersePosition(params.ayah, params.juz),
                    style: typography.caption.copyWith(
                      fontSize: 11.5,
                      color: colors.muted,
                    ),
                  ),
                ],
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final hasArabic = params.verseText.isNotEmpty;
                  final hasTranslation = params.translation.isNotEmpty;
                  final arabicOverflows =
                      hasArabic &&
                      textExceedsLines(
                        params.verseText,
                        arabicStyle,
                        constraints.maxWidth,
                        maxLines: _collapsedArabicLines,
                        direction: TextDirection.rtl,
                      );
                  final translationOverflows =
                      hasTranslation &&
                      textExceedsLines(
                        params.translation,
                        translationStyle,
                        constraints.maxWidth,
                        maxLines: _collapsedTranslationLines,
                      );
                  final collapsible = arabicOverflows || translationOverflows;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasArabic) ...[
                        const SizedBox(height: QurafySpacing.space3),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            params.verseText,
                            maxLines: _expanded ? null : _collapsedArabicLines,
                            overflow: _expanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                            style: arabicStyle,
                          ),
                        ),
                      ],
                      if (hasTranslation) ...[
                        const SizedBox(height: QurafySpacing.space2),
                        Text(
                          params.translation,
                          maxLines: _expanded
                              ? null
                              : _collapsedTranslationLines,
                          overflow: _expanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: translationStyle,
                        ),
                      ],
                      if (collapsible)
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: () => setState(() => _expanded = !_expanded),
                            borderRadius: BorderRadius.circular(8.0),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: QurafySpacing.space1,
                                vertical: QurafySpacing.space1,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _expanded
                                        ? context.l10n.tafsirCollapse
                                        : context.l10n.tafsirExpand,
                                    style: typography.caption.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: colors.muted,
                                    ),
                                  ),
                                  const SizedBox(width: 2.0),
                                  Icon(
                                    _expanded
                                        ? LucideIcons.chevronUp
                                        : LucideIcons.chevronDown,
                                    size: 14,
                                    color: colors.muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (question != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: QurafySpacing.space3,
                  ),
                  child: Container(height: 1, color: colors.edgeSoft),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    question,
                    textAlign: TextAlign.right,
                    style: typography.body.copyWith(
                      fontSize: 13.5,
                      height: 1.5,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (question != null) ...[
          const SizedBox(height: QurafySpacing.space2),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 24.0,
              height: 24.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                'K',
                style: typography.label.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: colors.muted,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

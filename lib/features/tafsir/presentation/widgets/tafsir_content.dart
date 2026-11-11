import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/utils/tafsir_html.dart';

/// Isi tafsir: HTML sederhana dari sumber dirapikan jadi paragraf, heading,
/// butir, dan teks tebal/miring — tanpa dependency HTML penuh.
class TafsirContent extends StatelessWidget {
  final String html;

  const TafsirContent({super.key, required this.html});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final blocks = parseTafsirHtml(html);

    if (blocks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, block) in blocks.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : _topSpacing(block)),
            child: Text.rich(
              TextSpan(
                children: [
                  if (block.kind == TafsirBlockKind.listItem)
                    const TextSpan(text: '•  '),
                  for (final span in block.spans)
                    TextSpan(
                      text: span.text,
                      style: TextStyle(
                        fontWeight: span.isBold ? FontWeight.w600 : null,
                        fontStyle: span.isItalic ? FontStyle.italic : null,
                      ),
                    ),
                ],
              ),
              style: _styleFor(block, typography, colors),
            ),
          ),
      ],
    );
  }

  double _topSpacing(TafsirBlock block) {
    return block.kind == TafsirBlockKind.heading
        ? QurafySpacing.space4
        : QurafySpacing.space3;
  }

  TextStyle _styleFor(
    TafsirBlock block,
    QurafyTypography typography,
    QurafyColors colors,
  ) {
    switch (block.kind) {
      case TafsirBlockKind.heading:
        return typography.body.copyWith(
          fontSize: block.headingLevel <= 2 ? 14.5 : 13.5,
          fontWeight: FontWeight.w600,
          height: 1.45,
          color: colors.ink,
        );
      case TafsirBlockKind.quote:
        return typography.body.copyWith(
          fontSize: 13.0,
          fontStyle: FontStyle.italic,
          height: 1.6,
          color: colors.muted,
        );
      case TafsirBlockKind.paragraph:
      case TafsirBlockKind.listItem:
        return typography.body.copyWith(
          fontSize: 13.5,
          height: 1.65,
          color: colors.body,
        );
    }
  }
}

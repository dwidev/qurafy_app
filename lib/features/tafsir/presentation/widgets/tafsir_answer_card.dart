import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../domain/entities/tafsir.dart';
import 'qurafy_avatar.dart';
import 'tafsir_content.dart';

/// Jawaban Qurafy berisi satu sumber tafsir aktif, dengan deretan pill sumber
/// di atas isinya.
class TafsirAnswerCard extends StatelessWidget {
  final List<Tafsir> sources;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const TafsirAnswerCard({
    super.key,
    required this.sources,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final selected = sources[selectedIndex];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const QurafyAvatar(),
        const SizedBox(width: QurafySpacing.space2 + 2),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: QurafySpacing.space1,
                  bottom: QurafySpacing.space2 - 2,
                ),
                child: const QurafySenderLabel(),
              ),
              QfSurfaceCard(
                radius: 18.0,
                padding: const EdgeInsets.all(QurafySpacing.space3 + 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sources.length > 1) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (index, source) in sources.indexed)
                              Padding(
                                padding: EdgeInsets.only(
                                  right: index == sources.length - 1
                                      ? 0
                                      : QurafySpacing.space2,
                                ),
                                child: QfPill(
                                  label: source.name.isEmpty
                                      ? source.source
                                      : source.name,
                                  isSelected: index == selectedIndex,
                                  dense: true,
                                  onTap: () => onSelect(index),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                    ],
                    TafsirContent(html: selected.text),
                    if (selected.attribution.isNotEmpty) ...[
                      const SizedBox(height: QurafySpacing.space3),
                      Text(
                        selected.attribution,
                        style: typography.caption.copyWith(
                          fontSize: 11.0,
                          height: 1.5,
                          color: colors.faint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

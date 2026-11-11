import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import 'qurafy_avatar.dart';

/// Kerangka kartu tafsir selama sumbernya masih dimuat.
///
/// Bentuknya mengikuti `TafsirAnswerCard` (avatar, label, pill sumber, paragraf)
/// supaya kartu tidak "melompat" saat isi asli muncul. Avatar dan nama Qurafy
/// tetap tampil apa adanya — yang dimuat adalah isi tafsirnya, bukan identitas
/// pengirimnya.
class TafsirAnswerSkeleton extends StatelessWidget {
  const TafsirAnswerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const QurafyAvatar(),
        const SizedBox(width: QurafySpacing.space2 + 2),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(
                  left: QurafySpacing.space1,
                  bottom: QurafySpacing.space2 - 2,
                ),
                child: QurafySenderLabel(),
              ),
              QfSurfaceCard(
                radius: 18.0,
                padding: const EdgeInsets.all(QurafySpacing.space3 + 2),
                child: const QfShimmer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          QfSkeleton(width: 64, height: 24, borderRadius: 100),
                          SizedBox(width: QurafySpacing.space2),
                          QfSkeleton(width: 88, height: 24, borderRadius: 100),
                          SizedBox(width: QurafySpacing.space2),
                          QfSkeleton(width: 56, height: 24, borderRadius: 100),
                        ],
                      ),
                      SizedBox(height: QurafySpacing.space4),
                      QfSkeleton(width: double.infinity, height: 12),
                      SizedBox(height: QurafySpacing.space2),
                      QfSkeleton(width: double.infinity, height: 12),
                      SizedBox(height: QurafySpacing.space2),
                      QfSkeleton(width: 220, height: 12),
                      SizedBox(height: QurafySpacing.space4),
                      QfSkeleton(width: double.infinity, height: 12),
                      SizedBox(height: QurafySpacing.space2),
                      QfSkeleton(width: 180, height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

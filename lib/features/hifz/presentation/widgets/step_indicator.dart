import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

/// Indikator langkah sesi hafalan (bawaan: Dengar → Ikuti → Sembunyi → Rekam).
///
/// Sengaja tanpa kotak atau pill. Label duduk langsung di atas garis tipis yang
/// terisi sepanjang langkah yang sudah dilalui, seperti penanda bab di buku.
/// Nama langkah yang sedang aktif berwarna `ink`, sisanya redup.
class StepIndicator extends StatelessWidget {
  final int currentIndex;
  final void Function(int index)? onTap;
  final List<String> labels;

  const StepIndicator({
    super.key,
    required this.currentIndex,
    this.onTap,
    this.labels = const ['Dengar', 'Ikuti', 'Sembunyi', 'Rekam'],
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final count = labels.length;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < count; i++)
              Expanded(
                child: Semantics(
                  button: onTap != null,
                  selected: i == currentIndex,
                  label:
                      '${context.l10n.hifzStepOf(i + 1, count)}: ${labels[i]}',
                  child: GestureDetector(
                    onTap: onTap == null ? null : () => onTap!(i),
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      height: 44.0,
                      child: Align(
                        alignment: i == 0
                            ? Alignment.centerLeft
                            : i == count - 1
                            ? Alignment.centerRight
                            : Alignment.center,
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          curve: Curves.easeOut,
                          style: typography.label.copyWith(
                            fontSize: 12.0,
                            fontWeight: i == currentIndex
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: i == currentIndex
                                ? colors.ink
                                : i < currentIndex
                                ? colors.muted
                                : colors.faint,
                          ),
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2.0),
        ClipRRect(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: (currentIndex + 1) / count),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 2.0,
              backgroundColor: colors.edgeSoft,
              valueColor: AlwaysStoppedAnimation<Color>(colors.ink),
            ),
          ),
        ),
      ],
    );
  }
}

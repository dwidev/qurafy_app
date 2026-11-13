import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';

/// Baris setelan slider di panel latar. Satu bentuk untuk semua.
class ShareCardBackdropSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String valueLabel;
  final ValueChanged<double> onChanged;

  const ShareCardBackdropSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                label,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  color: colors.muted,
                ),
              ),
              const Spacer(),
              Text(
                valueLabel,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  color: colors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2.0),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colors.accent,
              inactiveTrackColor: colors.edgeSoft,
              thumbColor: colors.accent,
              overlayColor: colors.accent.withValues(alpha: 0.10),
              trackHeight: 2.5,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 7.0,
                elevation: 1.0,
                pressedElevation: 1.0,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
              tickMarkShape: SliderTickMarkShape.noTickMark,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              padding: EdgeInsets.zero,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

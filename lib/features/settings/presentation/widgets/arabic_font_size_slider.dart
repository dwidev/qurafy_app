import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preferences_constants.dart';

class ArabicFontSizeSlider extends StatelessWidget {
  final double currentFontSize;
  final ValueChanged<double> onFontSizeChanged;

  const ArabicFontSizeSlider({
    super.key,
    required this.currentFontSize,
    required this.onFontSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Ukuran Huruf',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
                ),
                child: Text(
                  '${currentFontSize.toInt()} pt (${ReaderPreferencesConstants.getFontSizeLabel(currentFontSize)})',
                  style: typography.caption.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.accent,
                    fontSize: 12.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colors.accent,
              inactiveTrackColor: colors.edgeSoft,
              thumbColor: colors.accent,
              overlayColor: colors.accent.withValues(alpha: 0.12),
              trackHeight: 4.0,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9.0),
            ),
            child: Slider(
              value: currentFontSize.clamp(24.0, 52.0),
              min: 24.0,
              max: 52.0,
              divisions: 14,
              onChanged: onFontSizeChanged,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'A (24pt)',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.0,
                ),
              ),
              Text(
                'A (52pt)',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 14.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

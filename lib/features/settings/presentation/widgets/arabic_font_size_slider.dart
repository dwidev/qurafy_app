import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preferences_constants.dart';

/// Pengatur ukuran teks Arab — baris datar di dalam kartu form.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.settingsTextSizeLabel,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w500,
                  fontSize: 14.0,
                ),
              ),
            ),
            Text(
              context.l10n.settingsFontSizeValue(
                currentFontSize.toInt(),
                ReaderPreferencesConstants.getFontSizeLabel(
                  context,
                  currentFontSize,
                ),
              ),
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4.0),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: colors.accent,
            inactiveTrackColor: colors.edgeSoft,
            thumbColor: colors.accent,
            overlayColor: colors.accent.withValues(alpha: 0.10),
            trackHeight: 3.0,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8.0),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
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
              context.l10n.settingsFontSizeSmall,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.0,
              ),
            ),
            Text(
              context.l10n.settingsFontSizeLarge,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.0,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

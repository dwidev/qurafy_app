import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../share_card_data.dart';
import '../share_card_gradient.dart';
import 'share_card_backdrop_slider.dart';
import 'share_card_section_label.dart';

/// Isi panel "Latar": foto, blur, gradasi, dan efek cahaya.
///
/// Foto adalah latarnya; gradasi dan cahaya hanya lapisan opsional di atasnya.
class ShareCardBackdropPicker extends StatelessWidget {
  final ShareCardBackdrop selected;
  final ValueChanged<ShareCardBackdrop> onChanged;

  final double opacity;
  final ValueChanged<double> onOpacityChanged;

  final double blur;
  final ValueChanged<double> onBlurChanged;

  /// Gradasi latar aktif. Bisa dipakai di gaya kartu mana pun.
  final ShareCardGradient? gradient;
  final ValueChanged<ShareCardGradient?> onGradientChanged;

  final double gradientOpacity;
  final ValueChanged<double> onGradientOpacityChanged;

  final double glow;
  final ValueChanged<double> onGlowChanged;

  /// Tanpa latar sama sekali — hanya komponen kartu yang diekspor.
  final bool transparent;
  final ValueChanged<bool> onTransparentChanged;

  const ShareCardBackdropPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.opacity,
    required this.onOpacityChanged,
    required this.blur,
    required this.onBlurChanged,
    required this.gradient,
    required this.onGradientChanged,
    required this.gradientOpacity,
    required this.onGradientOpacityChanged,
    required this.glow,
    required this.onGlowChanged,
    required this.transparent,
    required this.onTransparentChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: ShareCardSectionLabel(text: 'Transparan')),
            Switch(
              value: transparent,
              onChanged: onTransparentChanged,
              activeThumbColor: colors.onAccent,
              activeTrackColor: colors.accent,
              inactiveThumbColor: colors.muted,
              inactiveTrackColor: colors.edgeSoft,
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space4),
        if (transparent) ...[
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Hanya komponen kartu yang digambar. PNG diekspor tanpa latar.',
            style: context.typography.caption.copyWith(color: colors.faint),
          ),
        ] else ...[
          ShareCardSectionLabel(text: 'Foto', value: selected.label),
          const SizedBox(height: QurafySpacing.space2),
          SizedBox(
            height: 58.0,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: EdgeInsets.zero,
              itemCount: ShareCardBackdrop.values.length,
              separatorBuilder: (context, index) => const SizedBox(width: 6.0),
              itemBuilder: (context, index) {
                final backdrop = ShareCardBackdrop.values[index];
                final isSelected = backdrop == selected;

                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: backdrop.label,
                  child: GestureDetector(
                    key: ValueKey(backdrop),
                    onTap: () => onChanged(backdrop),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      width: 58.0,
                      height: 58.0,
                      padding: const EdgeInsets.all(3.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                          color: isSelected
                              ? colors.accent
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: backdrop.asset == null
                              ? colors.edgeSoft
                              : null,
                          borderRadius: BorderRadius.circular(11.0),
                          image: backdrop.asset == null
                              ? null
                              : DecorationImage(
                                  image: AssetImage(backdrop.asset!),
                                  fit: BoxFit.cover,
                                ),
                        ),
                        child: backdrop.asset == null
                            ? Icon(
                                LucideIcons.ban,
                                size: 18.0,
                                color: colors.muted,
                              )
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (selected != ShareCardBackdrop.none) ...[
            const SizedBox(height: QurafySpacing.space3),
            ShareCardBackdropSlider(
              label: 'Opasitas foto',
              value: opacity,
              min: 0.15,
              max: 0.95,
              valueLabel: '${(opacity * 100).round()}%',
              onChanged: onOpacityChanged,
            ),
            const SizedBox(height: QurafySpacing.space4),
            ShareCardBackdropSlider(
              label: 'Blur foto',
              value: blur,
              min: 0.0,
              max: 24.0,
              valueLabel: blur < 0.5 ? 'Mati' : blur.round().toString(),
              onChanged: onBlurChanged,
            ),
          ],
          const SizedBox(height: QurafySpacing.space3),
          ShareCardSectionLabel(
            text: 'Gradien',
            value: gradient?.label ?? 'Tanpa',
          ),
          const SizedBox(height: QurafySpacing.space2),
          SizedBox(
            height: 42.0,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: EdgeInsets.zero,
              itemCount: ShareCardGradient.values.length + 1,
              separatorBuilder: (context, index) => const SizedBox(width: 6.0),
              itemBuilder: (context, index) {
                final isNone = index == 0;
                final item = isNone
                    ? null
                    : ShareCardGradient.values[index - 1];
                final isSelected = gradient == item;

                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: item?.label ?? 'Tanpa gradien',
                  child: GestureDetector(
                    key: isNone
                        ? const ValueKey('gradient-none')
                        : ValueKey<ShareCardGradient>(item!),
                    onTap: () => onGradientChanged(item),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      width: 30.0,
                      height: 30.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? colors.accent
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isNone ? colors.edgeSoft : null,
                          shape: BoxShape.circle,
                          gradient: isNone
                              ? null
                              : LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: shareCardGradientColors(
                                    item!,
                                    colors,
                                  ),
                                ),
                        ),
                        child: isNone
                            ? Icon(
                                LucideIcons.ban,
                                size: 14.0,
                                color: colors.muted,
                              )
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          if (gradient != null && selected != ShareCardBackdrop.none)
            ShareCardBackdropSlider(
              label: 'Kepekatan gradien',
              value: gradientOpacity,
              min: 0.1,
              max: 1.0,
              valueLabel: '${(gradientOpacity * 100).round()}%',
              onChanged: onGradientOpacityChanged,
            ),
          const SizedBox(height: QurafySpacing.space4),
          ShareCardBackdropSlider(
            label: 'Efek cahaya',
            value: glow,
            min: 0.0,
            max: 1.0,
            valueLabel: glow < 0.01 ? 'Mati' : '${(glow * 100).round()}%',
            onChanged: onGlowChanged,
          ),
        ],
      ],
    );
  }
}

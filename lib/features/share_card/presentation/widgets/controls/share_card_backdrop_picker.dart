import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/widgets/qf_paywall_bottom_sheet.dart';
import '../../../../../core/widgets/qf_pro_badge.dart';
import '../../../domain/constants/share_card_pro_catalog.dart';
import '../../share_card_data.dart';
import '../../share_card_pro_access.dart';
import '../../share_card_labels.dart';
import '../share_card_gradient.dart';
import 'share_card_backdrop_slider.dart';
import 'share_card_section_label.dart';

/// Isi panel "Latar": foto, blur, gradasi, dan efek cahaya.
///
/// Foto adalah latarnya; gradasi dan cahaya hanya lapisan opsional di atasnya.
/// Foto dan gradasi Pro ditandai dan membuka paywall saat ditekan.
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
    final l10n = context.l10n;
    final colors = context.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ShareCardSectionLabel(text: l10n.shareCardTransparent),
            ),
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
            l10n.shareCardTransparentHint,
            style: context.typography.caption.copyWith(color: colors.faint),
          ),
        ] else ...[
          ShareCardSectionLabel(
            text: l10n.shareCardPhotoLabel,
            value: shareCardBackdropLabel(selected, l10n),
          ),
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
                final isLocked = ShareCardProCatalog.locksBackdrop(
                  backdrop,
                  isPro: ShareCardProAccess.watch(context),
                );

                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: shareCardBackdropLabel(backdrop, l10n),
                  child: GestureDetector(
                    key: ValueKey(backdrop),
                    onTap: isLocked
                        ? () => QfPaywallBottomSheet.show(context: context)
                        : () => onChanged(backdrop),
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
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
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
                          if (isLocked)
                            Positioned(
                              right: 3.0,
                              bottom: 3.0,
                              child: const QfProBadge(size: 7.0),
                            ),
                        ],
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
              label: l10n.shareCardOpacityLabel,
              value: opacity,
              min: 0.15,
              max: 0.95,
              valueLabel: '${(opacity * 100).round()}%',
              onChanged: onOpacityChanged,
            ),
            const SizedBox(height: QurafySpacing.space4),
            ShareCardBackdropSlider(
              label: l10n.shareCardBlurLabel,
              value: blur,
              min: 0.0,
              max: 24.0,
              valueLabel: blur < 0.5
                  ? l10n.shareCardOff
                  : blur.round().toString(),
              onChanged: onBlurChanged,
            ),
          ],
          const SizedBox(height: QurafySpacing.space3),
          ShareCardSectionLabel(
            text: l10n.shareCardGradientLabel,
            value: gradient == null
                ? l10n.shareCardNone
                : shareCardGradientLabel(gradient!, l10n),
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
                final isLocked =
                    item != null &&
                    ShareCardProCatalog.locksGradient(
                      item,
                      isPro: ShareCardProAccess.watch(context),
                    );

                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: item == null
                      ? l10n.shareCardNoGradient
                      : shareCardGradientLabel(item, l10n),
                  child: GestureDetector(
                    key: isNone
                        ? const ValueKey('gradient-none')
                        : ValueKey<ShareCardGradient>(item!),
                    onTap: isLocked
                        ? () => QfPaywallBottomSheet.show(context: context)
                        : () => onGradientChanged(item),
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
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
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
                          if (isLocked)
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Container(
                                width: 13.0,
                                height: 13.0,
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  LucideIcons.lock,
                                  size: 8.0,
                                  color: colors.muted,
                                ),
                              ),
                            ),
                        ],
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
              label: l10n.shareCardGradientStrength,
              value: gradientOpacity,
              min: 0.1,
              max: 1.0,
              valueLabel: '${(gradientOpacity * 100).round()}%',
              onChanged: onGradientOpacityChanged,
            ),
          const SizedBox(height: QurafySpacing.space4),
          ShareCardBackdropSlider(
            label: l10n.shareCardGlow,
            value: glow,
            min: 0.0,
            max: 1.0,
            valueLabel: glow < 0.01
                ? l10n.shareCardOff
                : '${(glow * 100).round()}%',
            onChanged: onGlowChanged,
          ),
        ],
      ],
    );
  }
}

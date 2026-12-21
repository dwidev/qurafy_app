import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../state/ramadan_preview_mode.dart';
import '../state/ramadan_ui_controller.dart';
import 'ramadan_ornaments.dart';

/// Banner ringkas Mode Ramadan 1448 H yang tampil pada Beranda hanya ketika
/// [RamadanPreviewMode] aktif. Saat pratinjau nonaktif, widget ini mengembalikan
/// [SizedBox.shrink] sehingga tata letak Beranda eksisting tidak berubah.
class RamadanHomeBanner extends StatelessWidget {
  final VoidCallback? onTap;

  const RamadanHomeBanner({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: RamadanPreviewMode.instance,
      builder: (context, isEnabled, _) {
        if (!isEnabled) return const SizedBox.shrink();

        return ListenableBuilder(
          listenable: RamadanUiController.instance,
          builder: (context, _) {
            final colors = context.colors;
            final typography = context.typography;
            final l10n = context.l10n;
            final ornament = RamadanOrnamentPalette.of(context);
            final profile = RamadanUiController.instance.profile;

            return Padding(
              padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
              child: QfSurfaceCard(
                key: const ValueKey('ramadan_home_banner'),
                onTap: onTap ?? () => context.push(AppRouter.ramadanHomePath),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colors.heroGradientStart, colors.heroGradientEnd],
                ),
                border: Border.all(color: ornament.goldBorder, width: 1.0),
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: QurafySpacing.space3,
                ),
                child: Row(
                  children: [
                    const RamadanCompactMotif(size: 36.0),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.ramadanHomeBannerTitle,
                            style: typography.label.copyWith(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            l10n.ramadanHomeBannerSubtitle(
                              profile.currentDay,
                              profile.completedJuz,
                              profile.plan.targetJuz,
                            ),
                            style: typography.caption.copyWith(
                              fontSize: 12.0,
                              color: colors.muted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space2),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18.0,
                      color: colors.accent,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

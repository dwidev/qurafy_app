import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_preview_store.dart';

/// Satu baris tenang di beranda saat haid sedang berlangsung.
///
/// Sengaja tanpa kata "haid" di teks utama: beranda bisa terlihat orang lain.
/// Hanya muncul ketika [HaidPreviewStore.isActive]; selain itu tidak
/// menempati ruang sama sekali.
class HaidHomeBanner extends StatelessWidget {
  const HaidHomeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final store = HaidPreviewStore.instance;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        if (!store.isActive) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
          child: QfSurfaceCard(
            onTap: () => context.push(AppRouter.haidTrackerPath),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space3,
            ),
            child: Row(
              children: [
                Icon(LucideIcons.moon, size: 18, color: colors.body),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.haidBannerTitle,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        store.isPlanPaused
                            ? l10n.haidBannerSubtitlePaused
                            : l10n.haidBannerSubtitle,
                        style: typography.caption.copyWith(color: colors.muted),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
              ],
            ),
          ),
        );
      },
    );
  }
}

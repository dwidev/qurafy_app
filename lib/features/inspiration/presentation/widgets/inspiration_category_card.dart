import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/entities/inspiration_category.dart';
import 'inspiration_cover.dart';

/// Satu kartu kategori pada grid: cover, overlay gelap, judul, jumlah ayat,
/// panah.
class InspirationCategoryCard extends StatelessWidget {
  final InspirationCategory category;
  final VoidCallback onTap;

  /// `width / height` (AspectRatio). Default 1,0 untuk grid tiga kolom.
  final double aspectRatio;

  const InspirationCategoryCard({
    super.key,
    required this.category,
    required this.onTap,
    this.aspectRatio = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final cardWidth = (MediaQuery.sizeOf(context).width - 3 * 16) / 2;

    return QfSurfaceCard(
      radius: 18.0,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InspirationCover(
              slug: category.slug,
              width: cardWidth,
              alignment: aspectRatio > 1
                  ? Alignment.center
                  : const Alignment(-0.2, 0.0),
            ),
            // Overlay gelap dari token permukaan gelap, bukan hitam netral.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  // Gradient gelap khas Qurafy dari bawah ke atas: judul dan
                  // jumlah ayat tetap terbaca walau foto punya langit terang.
                  // Hitam netral hanya di bagian bawah; atas dibiarkan terang
                  // supaya foto tetap jadi fokus.
                  colors: [
                    Colors.black.withValues(alpha: 0.0),
                    Colors.black.withValues(alpha: 0.18),
                    Colors.black.withValues(alpha: 0.82),
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(QurafySpacing.space3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    category.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.inspirationAyahCount(
                            category.quoteCount,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                      Icon(
                        LucideIcons.arrowUpRight,
                        size: 14.0,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

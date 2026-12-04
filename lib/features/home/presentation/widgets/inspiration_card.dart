import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Banner menuju fitur Inspiration di dasar dashboard.
///
/// Dulu kartu ini menampilkan satu ayat hardcode. Ayat harian sekarang punya
/// jalurnya sendiri (widget pengingat dan notifikasi), jadi di sini kartu
/// berfungsi sebagai pintu masuk katalog, bukan pengganti ayat harian.
class InspirationCard extends StatelessWidget {
  final VoidCallback onTap;

  const InspirationCard({super.key, required this.onTap});

  /// Sama dengan banner halaman Inspiration; satu file, satu tampilan.
  static const String _asset = 'assets/images/inspiration/inspiration.jpg';

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = context.l10n;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 132.0,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  _asset,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      ColoredBox(color: context.colors.surface),
                ),
                // Scrim gelap di kiri: judul putih butuh latar yang cukup rata.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.black.withValues(alpha: 0.62),
                        Colors.black.withValues(alpha: 0.18),
                        Colors.black.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                    vertical: QurafySpacing.space3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        l10n.homeShortcutInspiration,
                        style: typography.heading.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 18.0,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space1),
                      Row(
                        children: [
                          Text(
                            l10n.inspirationAyahCount(10),
                            style: typography.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.86),
                            ),
                          ),
                          const SizedBox(width: QurafySpacing.space1),
                          Icon(
                            LucideIcons.arrowRight,
                            size: 16.0,
                            color: Colors.white.withValues(alpha: 0.86),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

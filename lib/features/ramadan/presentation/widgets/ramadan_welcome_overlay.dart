import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

/// Overlay blur Qurafy berisi sapaan hangat menyambut Ramadan 1448 H.
///
/// Tampil satu kali di Beranda pada login pertama pengguna selama tema Ramadan
/// aktif. Mengikuti aturan overlay Qurafy: blur penuh tanpa kartu, tipografi
/// tenang, aksen bulan sabit-bintang minimal khas Ramadan.
class RamadanWelcomeOverlay extends StatelessWidget {
  static const Key overlayKey = ValueKey('ramadan_welcome_overlay');
  static const Key ctaKey = ValueKey('ramadan_welcome_cta');
  static const String seenPreferencePrefix = 'ramadan_1448_welcome_seen_';

  const RamadanWelcomeOverlay({super.key});

  static String preferenceKeyFor(String userId) =>
      '$seenPreferencePrefix$userId';

  /// Menampilkan overlay bila [userId] belum pernah melihat sapaan ini.
  static Future<void> maybeShow(
    BuildContext context, {
    required String userId,
  }) async {
    final bool seen;
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      seen = prefs.getBool(preferenceKeyFor(userId)) ?? false;
    } catch (_) {
      return;
    }
    if (seen) return;
    try {
      await prefs.setBool(preferenceKeyFor(userId), true);
    } catch (_) {}
    if (!context.mounted) return;
    await show(context);
  }

  /// Menampilkan overlay sapaan Ramadan.
  static Future<void> show(BuildContext context) {
    return QfBlurOverlay.show<void>(
      context,
      semanticsLabel: context.l10n.ramadanWelcomeSemanticsLabel,
      child: const RamadanWelcomeOverlay(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: QurafyTheme.dark,
      child: Builder(
        builder: (context) {
          final colors = context.colors;
          final typography = context.typography;
          final l10n = context.l10n;
          final palette = RamadanOrnamentPalette.dark;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space5,
                vertical: QurafySpacing.space8,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400.0),
                  child: Column(
                    key: overlayKey,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RamadanBrandMark(
                        size: 48.0,
                        crescentColor: palette.gold,
                        starColor: palette.gold,
                      ),
                      const SizedBox(height: QurafySpacing.space5),
                      Text(
                        l10n.ramadanWelcomeEyebrow,
                        textAlign: TextAlign.center,
                        style: typography.caption.copyWith(
                          color: palette.gold,
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.2,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      Text(
                        l10n.ramadanWelcomeTitle,
                        textAlign: TextAlign.center,
                        style: typography.heading.copyWith(
                          color: colors.ink,
                          fontSize: 32.0,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      Text(
                        l10n.ramadanWelcomeBody,
                        textAlign: TextAlign.center,
                        style: typography.body.copyWith(
                          color: colors.muted,
                          fontSize: 15.0,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space6),
                      QfButton(
                        key: ctaKey,
                        label: l10n.ramadanWelcomeCta,
                        variant: QfButtonVariant.light,
                        size: QfButtonSize.lg,
                        expand: true,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

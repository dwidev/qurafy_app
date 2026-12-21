import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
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
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400.0),
                    child: Column(
                      key: overlayKey,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _WelcomeOrnament(),
                        const SizedBox(height: QurafySpacing.space4),
                        Text(
                          l10n.ramadanWelcomeArabic,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: typography.arabic.copyWith(
                            color: palette.gold,
                            fontSize: 36.0,
                            height: 1.7,
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _GoldRule(color: palette.gold.withValues(alpha: 0.6)),
                            const SizedBox(width: 10.0),
                            RamadanBrandMark(
                              size: 18.0,
                              crescentColor: palette.gold,
                              starColor: palette.gold,
                            ),
                            const SizedBox(width: 10.0),
                            _GoldRule(color: palette.gold.withValues(alpha: 0.6)),
                          ],
                        ),
                        const SizedBox(height: QurafySpacing.space4),
                        Text(
                          l10n.ramadanWelcomeTitle,
                          textAlign: TextAlign.center,
                          style: typography.fontVoice.copyWith(
                            color: colors.ink,
                            fontSize: 30.0,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space3),
                        Text(
                          l10n.ramadanWelcomeBody,
                          textAlign: TextAlign.center,
                          style: typography.body.copyWith(
                            color: colors.muted,
                            fontSize: 14.5,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: QurafySpacing.space6),
                        Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(999.0),
                          child: Ink(
                            decoration: BoxDecoration(
                              color: palette.gold,
                              borderRadius: BorderRadius.circular(999.0),
                            ),
                            child: InkWell(
                              key: ctaKey,
                              onTap: () => Navigator.of(context).pop(),
                              borderRadius: BorderRadius.circular(999.0),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 52.0,
                                  minWidth: 200.0,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32.0,
                                    vertical: 14.0,
                                  ),
                                  child: Center(
                                    child: Text(
                                      l10n.ramadanWelcomeCta,
                                      textAlign: TextAlign.center,
                                      style: typography.label.copyWith(
                                        color: const Color(0xFF211606),
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

/// Ornamen pembuka sapaan: lengkung bulan sabit besar dengan bintang kecil.
class _WelcomeOrnament extends StatelessWidget {
  const _WelcomeOrnament();

  @override
  Widget build(BuildContext context) {
    final palette = RamadanOrnamentPalette.dark;
    return SizedBox(
      width: 86.0,
      height: 86.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 86.0,
            height: 86.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: palette.gold.withValues(alpha: 0.28),
                width: 1.0,
              ),
            ),
          ),
          RamadanBrandMark(
            size: 46.0,
            crescentColor: palette.gold,
            starColor: palette.gold,
          ),
        ],
      ),
    );
  }
}

class _GoldRule extends StatelessWidget {
  final Color color;

  const _GoldRule({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 36.0, height: 1.0, color: color);
  }
}

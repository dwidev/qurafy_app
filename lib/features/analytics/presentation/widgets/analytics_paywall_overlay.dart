import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_pro_badge.dart';

/// Overlay paywall halaman Statistik untuk pengguna Gratis: latar ber-blur tipis
/// sehingga grafik tetap terlihat samar di belakang, dengan kartu putih elegan
/// di tengah layar berisi lencana emas `QfProMedalBadge` dan daftar fitur bersekat.
class AnalyticsPaywallOverlay extends StatefulWidget {
  const AnalyticsPaywallOverlay({super.key});

  @override
  State<AnalyticsPaywallOverlay> createState() =>
      _AnalyticsPaywallOverlayState();
}

class _AnalyticsPaywallOverlayState extends State<AnalyticsPaywallOverlay>
    with SingleTickerProviderStateMixin {
  static const double _maxBlurSigma = 3.2;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 920),
  );
  late final Animation<double> _reveal = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.60, 1.0, curve: Curves.easeOutCubic),
  );
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismissAndPop() {
    setState(() => _dismissing = true);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissing) return const SizedBox.shrink();

    final colors = context.colors;
    final topInset = MediaQuery.paddingOf(context).top;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseAlpha = isDark ? 0.34 : 0.22;

    return Positioned.fill(
      child: PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) setState(() => _dismissing = true);
        },
        child: AnimatedBuilder(
          animation: _reveal,
          builder: (context, cardChild) {
            final progress = _reveal.value;
            if (progress <= 0.0) {
              return const SizedBox.shrink();
            }

            return Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: _maxBlurSigma * progress,
                          sigmaY: _maxBlurSigma * progress,
                        ),
                        child: ColoredBox(
                          color: colors.paper.withValues(
                            alpha: baseAlpha * progress,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                    ),
                  ),
                  Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        QurafySpacing.space6,
                        topInset + 56.0,
                        QurafySpacing.space6,
                        QurafySpacing.space6,
                      ),
                      child: Opacity(
                        opacity: progress,
                        child: Transform.translate(
                          offset: Offset(0.0, 14.0 * (1.0 - progress)),
                          child: cardChild,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: topInset + QurafySpacing.space2,
                    right: QurafySpacing.space3,
                    child: Opacity(
                      opacity: progress,
                      child: _OverlayCloseButton(onPressed: _dismissAndPop),
                    ),
                  ),
                ],
              ),
            );
          },
          child: _AnalyticsProCard(onDismiss: _dismissAndPop),
        ),
      ),
    );
  }
}

/// Tombol tutup bundar ringkas (visual 34dp, area sentuh penuh 48x48dp) di pojok kanan atas.
class _OverlayCloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _OverlayCloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: 'Tutup pratinjau statistik',
      child: Tooltip(
        message: 'Kembali',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            width: 48.0,
            height: 48.0,
            child: Center(
              child: Material(
                color: colors.surface,
                shape: CircleBorder(
                  side: BorderSide(color: colors.edgeSoft, width: 1.0),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  child: SizedBox(
                    width: 34.0,
                    height: 34.0,
                    child: Icon(LucideIcons.x, size: 16.0, color: colors.ink),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu permukaan putih bersih di tengah layar dengan lencana emas `QfProMedalBadge`,
/// kontainer daftar manfaat bersekat seperti gaya sebelumnya, dan tombol CTA gelap elegan.
class _AnalyticsProCard extends StatelessWidget {
  final VoidCallback onDismiss;

  const _AnalyticsProCard({required this.onDismiss});

  void _openPlans(BuildContext context) {
    GoRouter.maybeOf(context)?.push(AppRouter.subscriptionPlansPath);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 368.0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(26.0, 26.0, 26.0, 22.0),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(24.0),
          border: Border.all(color: colors.edge, width: 1.0),
          boxShadow: [
            ...qfCardShadow(context),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
              blurRadius: 32.0,
              offset: const Offset(0.0, 10.0),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/logo.png',
                        width: 18.0,
                        height: 18.0,
                        filterQuality: FilterQuality.medium,
                        cacheWidth: 54,
                      ),
                      const SizedBox(width: 7.0),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: QfQurafyProWordmark(
                            fontSize: 15.0,
                            textColor: colors.ink,
                            badgeSize: 8.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10.0),
                const QfProMedalBadge(size: 30.0),
              ],
            ),
            const SizedBox(height: 16.0),
            Text(
              'Kenali ritme & waktu terbaik tilawahmu',
              style: typo.heading.copyWith(
                fontSize: 20.0,
                fontWeight: FontWeight.w600,
                color: colors.ink,
                height: 1.26,
                letterSpacing: -0.35,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              'Pantau tren bacaan mingguan hingga tahunan, jam paling khusyuk, dan progres khatammu.',
              style: typo.body.copyWith(
                fontSize: 13.0,
                color: colors.muted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22.0),
            Container(
              decoration: BoxDecoration(
                color: colors.paper.withValues(alpha: isDark ? 0.35 : 0.60),
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: colors.edgeSoft, width: 1.0),
              ),
              child: Column(
                children: [
                  const _AnalyticsHighlightRow(
                    icon: LucideIcons.chartColumn,
                    title: 'Grafik mingguan, bulanan, & tahunan',
                    subtitle: 'Lacak konsistensi halaman dari waktu ke waktu',
                  ),
                  Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
                  const _AnalyticsHighlightRow(
                    icon: LucideIcons.clock,
                    title: 'Pola jam baca & kecepatan halaman',
                    subtitle: 'Temukan waktu tilawah paling fokus setiap hari',
                  ),
                  Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
                  const _AnalyticsHighlightRow(
                    icon: LucideIcons.calendarCheck,
                    title: 'Rekap perjalanan & ekspor riwayat',
                    subtitle: 'Simpan arsip CSV dan bagikan capaian khatam',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24.0),
            QfButton(
              label: 'Buka dengan Qurafy Pro',
              onPressed: () => _openPlans(context),
              variant: isDark ? QfButtonVariant.light : QfButtonVariant.dark,
              size: QfButtonSize.lg,
              expand: true,
            ),
            const SizedBox(height: 6.0),
            Center(
              child: TextButton(
                onPressed: onDismiss,
                style: TextButton.styleFrom(
                  foregroundColor: colors.muted,
                  minimumSize: const Size(48.0, 42.0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 6.0,
                  ),
                ),
                child: Text(
                  'Nanti saja',
                  style: typo.label.copyWith(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              'Bacaan mushaf & rencana khatam harian tetap gratis',
              textAlign: TextAlign.center,
              style: typo.caption.copyWith(
                fontSize: 11.0,
                color: colors.faint,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu baris fitur di dalam bingkai bersekat lengkap dengan judul dan subjudul.
class _AnalyticsHighlightRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _AnalyticsHighlightRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 13.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icon, size: 17.0, color: colors.muted),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typo.label.copyWith(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: typo.caption.copyWith(
                    fontSize: 11.5,
                    color: colors.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

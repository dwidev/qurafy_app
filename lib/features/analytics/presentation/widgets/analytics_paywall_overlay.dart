import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_pro_badge.dart';

/// Overlay paywall halaman Statistik untuk tier Free.
///
/// Statistik dummy tampil dan bar chart selesai beranimasi dulu, baru
/// overlay ini fade-in: blur lembut + scrim tipis, kartu info di tengah,
/// tombol tutup di kanan atas. Selama overlay tampil, tap ke konten
/// belakang ditahan.
class AnalyticsPaywallOverlay extends StatefulWidget {
  const AnalyticsPaywallOverlay({super.key});

  @override
  State<AnalyticsPaywallOverlay> createState() =>
      _AnalyticsPaywallOverlayState();
}

class _AnalyticsPaywallOverlayState extends State<AnalyticsPaywallOverlay>
    with SingleTickerProviderStateMixin {
  static const double _blurSigma = 10.0;
  static const Duration _appearDelay = Duration(milliseconds: 650);

  late final AnimationController _controller;
  late final Animation<double> _fade;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    // Bar chart butuh ~900 ms untuk naik; beri jeda supaya statistik
    // sempat terlihat dulu sebelum overlay menutup.
    Future.delayed(_appearDelay, () {
      if (!mounted) return;
      setState(() => _visible = true);
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Sembunyikan overlay sebelum pop — supaya blur tidak ikut
  /// membayangi halaman tujuan selama animasi transisi keluar.
  void _dismissAndPop() {
    setState(() => _visible = false);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return Positioned.fill(
      child: PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) setState(() => _visible = false);
        },
        child: AnimatedBuilder(
          animation: _fade,
          builder: (context, child) {
            final progress = _fade.value;
            if (progress == 0.0 && !_controller.isAnimating) {
              return const SizedBox.shrink();
            }

            // Material transparan supaya teks tidak dapat underline debug.
            return Material(
              type: MaterialType.transparency,
              child: Stack(
                children: [
                  // Blur + scrim yang menguat seiring fade-in.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: _blurSigma * progress,
                          sigmaY: _blurSigma * progress,
                        ),
                        child: ColoredBox(
                          color: _scrimColor(context, progress),
                        ),
                      ),
                    ),
                  ),
                  // Tahan tap ke konten belakang selama overlay tampil.
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                    ),
                  ),
                  // Kartu info di tengah.
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space6,
                        vertical: QurafySpacing.space8,
                      ),
                      child: Opacity(
                        opacity: progress,
                        child: Transform.translate(
                          offset: Offset(0.0, 16.0 * (1 - progress)),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                  // Tombol tutup: keluar halaman karena statistik tetap
                  // terkunci.
                  Positioned(
                    top:
                        MediaQuery.of(context).padding.top +
                        QurafySpacing.space3,
                    right: QurafySpacing.space4,
                    child: Opacity(
                      opacity: progress,
                      child: _CloseButton(onPressed: _dismissAndPop),
                    ),
                  ),
                ],
              ),
            );
          },
          child: _PaywallCard(
            onSeePlans: () => context.push(AppRouter.subscriptionPlansPath),
          ),
        ),
      ),
    );
  }

  Color _scrimColor(BuildContext context, double progress) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseAlpha = isDark ? 0.55 : 0.45;
    return context.colors.paper.withValues(alpha: baseAlpha * progress);
  }
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: colors.surface,
      shape: CircleBorder(side: BorderSide(color: colors.edge)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(9.0),
          child: Icon(LucideIcons.x, size: 18.0, color: colors.ink),
        ),
      ),
    );
  }
}

class _PaywallCard extends StatelessWidget {
  final VoidCallback onSeePlans;

  const _PaywallCard({required this.onSeePlans});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      constraints: const BoxConstraints(maxWidth: 360.0),
      padding: const EdgeInsets.all(28.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(color: colors.edge, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 32.0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const QfProBadge(size: 14.0),
          const SizedBox(height: 14.0),
          Text(
            'Statistik Lengkap',
            textAlign: TextAlign.center,
            style: typo.heading.copyWith(
              fontSize: 22.0,
              fontWeight: FontWeight.w700,
              color: colors.ink,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Bagian ini terbuka untuk Qurafy Pro — biar kamu tahu '
            'seperti apa analisis tilawah yang bisa kamu dapat.',
            textAlign: TextAlign.center,
            style: typo.caption.copyWith(
              fontSize: 13.0,
              color: colors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20.0),
          _BenefitRow(
            icon: LucideIcons.chartLine,
            title: 'Grafik & metrik mingguan',
            subtitle: 'Durasi, halaman, dan sesi baca tiap hari.',
          ),
          const SizedBox(height: 14.0),
          _BenefitRow(
            icon: LucideIcons.calendarCheck,
            title: 'Kalender konsistensi',
            subtitle: 'Lihat streak dan hari yang terlewat.',
          ),
          const SizedBox(height: 14.0),
          _BenefitRow(
            icon: LucideIcons.clock,
            title: 'Waktu produktif & kecepatan baca',
            subtitle: 'Tahu ritme tilawah terbaikmu.',
          ),
          const SizedBox(height: 24.0),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.onAccent,
              elevation: 0,
              minimumSize: const Size.fromHeight(48.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              ),
            ),
            onPressed: onSeePlans,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Lihat Paket Qurafy Pro',
                  style: typo.body.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.0,
                    color: colors.onAccent,
                  ),
                ),
                const SizedBox(width: 8.0),
                _AnimatedArrow(color: colors.onAccent),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedArrow extends StatefulWidget {
  final Color color;

  const _AnimatedArrow({required this.color});

  @override
  State<_AnimatedArrow> createState() => _AnimatedArrowState();
}

class _AnimatedArrowState extends State<_AnimatedArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(0.28, 0),
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Icon(LucideIcons.arrowRight, size: 18.0, color: widget.color),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18.0, color: colors.accent),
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
                  fontSize: 12.0,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

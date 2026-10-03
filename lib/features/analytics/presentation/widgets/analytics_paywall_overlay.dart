import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';

/// Overlay paywall halaman Statistik untuk tier Free.
///
/// Design Read: in-app overlay, calm editorial minimal, dial ENERGY 1 /
/// RHYTHM 1 / MOTION 1. Flat surface, no gradient, no pill badge, no
/// accent icons. One green accent on CTA only.
///
/// Reasons (R-31):
/// - surface+edge only: keep context calm; gradient reserved for hero
///   banner per design-system §3.
/// - left-aligned "Qurafy PRO" wordmark: identity motif Lora, not
///   center template.
/// - benefit list as bordered list with dividers: equal weight, honest
///   layout, no mosaic.
/// - icons muted: avoid accent everywhere; relevance is enough
///   (chartColumn=analytics, refreshCw=recovery loop, share2=share).
/// - radii 24/16/12 from spacing scale: modal>list>button hierarchy.
/// - copy Indonesian plain, no buzzwords, MR-21 no loss threat.
/// - close button top-right: exits page (analytics remains locked),
///   blur hides before pop.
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
    // Delay agar statistik dummy + bar chart selesai animasi naik dulu.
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
  /// membayangi halaman tujuan selama transisi keluar.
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
                  // Tombol tutup kanan atas: keluar halaman.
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
          child: const _PaywallCard(),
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
          padding: const EdgeInsets.all(8.0),
          child: Icon(LucideIcons.x, size: 18.0, color: colors.ink),
        ),
      ),
    );
  }
}

class _PaywallCard extends StatelessWidget {
  const _PaywallCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      constraints: const BoxConstraints(maxWidth: 360.0),
      padding: const EdgeInsets.all(28.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(color: colors.edge, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 32.0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header editorial: "Qurafy PRO"
          Row(
            children: [
              Text(
                'Qurafy',
                style: typo.fontVoice.copyWith(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
              const SizedBox(width: 4.0),
              Text(
                'PRO',
                style: typo.caption.copyWith(
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: colors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            'Jadwal berubah, khatam tetap jalan',
            style: typo.heading.copyWith(
              fontSize: 20.0,
              fontWeight: FontWeight.w700,
              color: colors.ink,
              height: 1.25,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Bagian ini bagian dari Qurafy Pro. Bacaan Al-Quran dan rencana '
            'khatam aktif tetap bisa dipakai seperti biasa.',
            style: typo.body.copyWith(
              fontSize: 13.0,
              color: colors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          // Benefit list: bordered container with dividers
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: colors.edgeSoft, width: 1.0),
            ),
            child: Column(
              children: [
                _BenefitRow(
                  icon: LucideIcons.chartColumn,
                  title: 'Statistik perjalanan lengkap',
                  subtitle: 'Mingguan, bulanan, dan tahunan',
                ),
                Divider(height: 1.0, color: colors.edgeSoft),
                _BenefitRow(
                  icon: LucideIcons.refreshCw,
                  title: 'Jeda dan pemulihan tanpa batas',
                  subtitle: 'Atur ulang jadwal saat hidup mengganggu',
                ),
                Divider(height: 1.0, color: colors.edgeSoft),
                _BenefitRow(
                  icon: LucideIcons.share2,
                  title: 'Arsip yang bisa diekspor dan dibagikan',
                  subtitle: 'Simpan CSV dan bagikan pencapaian',
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          SizedBox(
            width: double.infinity,
            height: 48.0,
            child: FilledButton(
              onPressed: () => context.push(AppRouter.subscriptionPlansPath),
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.onAccent,
                elevation: 0.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
              child: Text(
                'Lihat Paket Pro',
                style: typo.label.copyWith(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                  color: colors.onAccent,
                ),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Center(
            child: TextButton(
              onPressed: () => context.pop(),
              style: TextButton.styleFrom(
                foregroundColor: colors.muted,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 10.0,
                ),
                minimumSize: const Size(44.0, 44.0),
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
          const SizedBox(height: QurafySpacing.space1),
          Center(
            child: Text(
              'Teks mushaf, terjemahan, dan audio qari tetap gratis',
              textAlign: TextAlign.center,
              style: typo.caption.copyWith(
                fontSize: 11.0,
                color: colors.muted,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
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

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 14.0,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space3),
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
                    height: 1.3,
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

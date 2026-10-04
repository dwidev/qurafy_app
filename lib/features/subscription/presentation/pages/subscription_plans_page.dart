import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/entitlement.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/entitlement_state.dart';
import '../widgets/free_plan_card.dart';
import '../widgets/subscription_plan_card.dart';

class SubscriptionPlansPage extends StatefulWidget {
  const SubscriptionPlansPage({super.key});

  @override
  State<SubscriptionPlansPage> createState() => _SubscriptionPlansPageState();
}

class _SubscriptionPlansPageState extends State<SubscriptionPlansPage> {
  late final PageController _pageController;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 1, viewportFraction: 0.82);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: 20.0, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Langganan',
          style: typo.heading.copyWith(
            fontSize: 18.0,
            fontWeight: FontWeight.w700,
            color: colors.ink,
          ),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<EntitlementCubit, EntitlementState>(
          builder: (context, state) {
            final isPro = state is EntitlementLoaded && state.entitlement.isPro;
            final entitlement = state is EntitlementLoaded
                ? state.entitlement
                : Entitlement.free;

            if (isPro) {
              return _ProStatusView(entitlement: entitlement);
            }

            return _CatalogSliderView(
              pageController: _pageController,
              currentPage: _currentPage,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
            );
          },
        ),
      ),
    );
  }
}

class _CatalogSliderView extends StatelessWidget {
  final PageController pageController;
  final int currentPage;
  final ValueChanged<int> onPageChanged;

  const _CatalogSliderView({
    required this.pageController,
    required this.currentPage,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final cards = <Widget>[
      const FreePlanCard(),
      const SubscriptionPlanCard(isAnnual: true),
      const SubscriptionPlanCard(isAnnual: false),
    ];

    return Column(
      children: [
        // Header: editorial dengan accent bar — single focal point.
        // Gradient dilarang di sini (§7.7: hanya hero banner boleh gradient).
        Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            8.0,
            QurafySpacing.space4,
            0,
          ),
          child: Column(
            children: [
              // Accent bar: satu-satunya aksen visual header (R-31: one accent).
              Container(
                width: 48.0,
                height: 3.0,
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              Text(
                'Jadwal berubah, khatam tetap jalan',
                textAlign: TextAlign.center,
                style: typo.fontVoice.copyWith(
                  fontSize: 24.0,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                  height: 1.2,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                'Seluruh konten Al-Quran tetap bebas akses selamanya',
                textAlign: TextAlign.center,
                style: typo.body.copyWith(
                  fontSize: 14.0,
                  color: colors.muted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space6),
        // Sliding tab indicator: flat, tanpa shadow
        _SmoothSliderTabs(
          currentIndex: currentPage,
          onTapTab: (idx) {
            pageController.animateToPage(
              idx,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOutCubic,
            );
          },
        ),
        const SizedBox(height: QurafySpacing.space1),
        // Slider Card Carousel fleksibel yang mengambang di tengah
        Expanded(
          child: Center(
            child: PageView.builder(
              controller: pageController,
              onPageChanged: onPageChanged,
              padEnds: true,
              itemCount: cards.length,
              itemBuilder: (context, index) {
                return AnimatedBuilder(
                  animation: pageController,
                  builder: (context, child) {
                    double scale = 1.0;
                    if (pageController.position.haveDimensions) {
                      final page =
                          pageController.page ??
                          pageController.initialPage.toDouble();
                      final diff = (page - index).abs();
                      scale = (1.0 - (diff * 0.10)).clamp(0.90, 1.0);
                    } else {
                      scale = index == currentPage ? 1.0 : 0.90;
                    }

                    final isActive = index == currentPage;

                    return Center(
                      child: Transform.scale(
                        scale: scale,
                        alignment: Alignment.center,
                        child: Opacity(
                          opacity: isActive ? 1.0 : 0.52,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                              vertical: 4.0,
                            ),
                            child: child,
                          ),
                        ),
                      ),
                    );
                  },
                  child: cards[index],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 6.0),
        // Footer: Restore Purchase & Legal Notice
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => _showRestoreSnack(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 2.0,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Pulihkan Pembelian',
                  style: typo.label.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                    decoration: TextDecoration.underline,
                    decorationColor: colors.faint,
                  ),
                ),
              ),
              const SizedBox(height: 3.0),
              Text(
                'Diproses oleh Google Play / App Store.\n'
                'Teks mushaf, terjemahan, & audio qari tetap gratis.',
                textAlign: TextAlign.center,
                style: typo.caption.copyWith(
                  fontSize: 10.0,
                  color: colors.faint,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmoothSliderTabs extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTapTab;

  const _SmoothSliderTabs({required this.currentIndex, required this.onTapTab});

  static const _labels = ['Free', 'Tahunan', 'Bulanan'];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    // Alignment X untuk indicator meluncur halus:
    // Index 0: -1.0 (kiri), Index 1: 0.0 (tengah), Index 2: 1.0 (kanan)
    final alignX = (currentIndex - 1).toDouble();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 46.0),
      height: 38.0,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = (constraints.maxWidth) / _labels.length;

          return Stack(
            children: [
              // Sliding indicator: surface + border tipis, tanpa shadow
              AnimatedAlign(
                alignment: Alignment(alignX, 0.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOutCubic,
                child: Container(
                  width: tabWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    border: Border.all(color: colors.edge, width: 1.0),
                  ),
                ),
              ),
              // Tab Labels
              Row(
                children: List.generate(_labels.length, (index) {
                  final isSelected = index == currentIndex;
                  final isYearly = index == 1;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTapTab(index),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: typo.label.copyWith(
                                fontSize: 12.0,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected ? colors.ink : colors.muted,
                              ),
                              child: Text(_labels[index]),
                            ),
                            if (isYearly) ...[
                              const SizedBox(width: 4.0),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.accentSoft,
                                  borderRadius: BorderRadius.circular(
                                    QurafySpacing.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  'Hemat',
                                  style: typo.caption.copyWith(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.w700,
                                    color: colors.accent,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProStatusView extends StatelessWidget {
  final Entitlement entitlement;

  const _ProStatusView({required this.entitlement});

  static const _featureIcons = <String, IconData>{
    'Seluruh akses paket Free': LucideIcons.bookOpen,
    'Jeda & Smart Recovery tanpa batas': LucideIcons.refreshCw,
    'Analitik tilawah mendalam': LucideIcons.chartColumn,
    'Pengingat cerdas tilawah': LucideIcons.bell,
    'Kustom jam notifikasi': LucideIcons.clock,
    'Ekspor riwayat ke CSV': LucideIcons.download,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final expiryText = entitlement.expiresAt != null
        ? 'Aktif hingga ${_formatDate(entitlement.expiresAt!)}'
        : 'Anggota Pendiri · akses selamanya';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header editorial sama seperti paywall §11 (R-31: identitas
          // konsisten antara paywall & status).
          Row(
            children: [
              Text(
                'Qurafy',
                style: typo.fontVoice.copyWith(
                  fontSize: 16.0,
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
              const SizedBox(width: 8.0),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.0,
                  vertical: 2.0,
                ),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: Text(
                  'AKTIF',
                  style: typo.caption.copyWith(
                    fontSize: 9.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: colors.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            'Paketmu aktif',
            style: typo.heading.copyWith(
              fontSize: 22.0,
              fontWeight: FontWeight.w700,
              color: colors.ink,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Semua fitur Pro sudah terbuka di akunmu.',
            style: typo.body.copyWith(
              fontSize: 13.5,
              color: colors.muted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: colors.edgeSoft, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36.0,
                      height: 36.0,
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.crown,
                        size: 18.0,
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ringkasan paket',
                            style: typo.label.copyWith(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                              color: colors.ink,
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            expiryText,
                            style: typo.caption.copyWith(
                              fontSize: 12.0,
                              color: colors.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space4),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Column(
                    children: [
                      for (
                        var i = 0;
                        i < SubscriptionPlanCard.features.length;
                        i++
                      ) ...[
                        if (i > 0) Divider(height: 1.0, color: colors.edgeSoft),
                        _ProBenefitRow(
                          icon:
                              _featureIcons[SubscriptionPlanCard
                                  .features[i]
                                  .$1] ??
                              LucideIcons.check,
                          title: SubscriptionPlanCard.features[i].$1,
                          subtitle: SubscriptionPlanCard.features[i].$2,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.ink,
                      side: BorderSide(color: colors.edge, width: 1.0),
                      minimumSize: const Size.fromHeight(46.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    onPressed: () => _showRestoreSnack(context),
                    child: Text(
                      'Pulihkan Pembelian',
                      style: typo.label.copyWith(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'Diproses oleh Google Play / App Store.\n'
            'Teks mushaf, terjemahan, & audio qari tetap gratis.',
            textAlign: TextAlign.center,
            style: typo.caption.copyWith(
              fontSize: 11.0,
              color: colors.faint,
              height: 1.4,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

class _ProBenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const _ProBenefitRow({
    required this.icon,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 12.0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16.0, color: colors.muted),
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
                if (subtitle != null) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    subtitle!,
                    style: typo.caption.copyWith(
                      fontSize: 11.0,
                      color: colors.faint,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showRestoreSnack(BuildContext context) async {
  final cubit = context.read<EntitlementCubit>();
  await cubit.refresh();
  if (!context.mounted) return;
  final typo = context.typography;
  final colors = context.colors;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        'Status langganan berhasil diperbarui.',
        style: typo.body.copyWith(color: colors.ink),
      ),
      backgroundColor: colors.surface,
    ),
  );
}

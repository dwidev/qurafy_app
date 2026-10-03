import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_hero_banner.dart';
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
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            6.0,
            QurafySpacing.space4,
            0,
          ),
          child: Column(
            children: [
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: typo.heading.copyWith(
                    fontSize: 22.0,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                  ),
                  children: [
                    const TextSpan(text: 'Pilih Paket '),
                    TextSpan(
                      text: 'Qurafy',
                      style: typo.fontVoice.copyWith(
                        fontSize: 23.0,
                        fontWeight: FontWeight.w600,
                        color: colors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3.0),
              Text(
                'Seluruh konten Al-Quran tetap bebas akses selamanya',
                textAlign: TextAlign.center,
                style: typo.caption.copyWith(
                  fontSize: 12.5,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space8),
        // Smooth Sliding Tab Indicator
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
              // Sliding Indicator Pill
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
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 1),
                      ),
                    ],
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
                                  color: colors.accent.withValues(alpha: 0.15),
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final expiryText = entitlement.expiresAt != null
        ? 'Paket aktif hingga ${_formatDate(entitlement.expiresAt!)}.'
        : 'Status Anggota Pendiri — akses selamanya.';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QfHeroBanner(
            categoryLabel: 'LANGGANAN',
            title: 'Paket Pro Aktif',
            description:
                'Semua fitur eksklusif Qurafy Pro telah terbuka untuk akunmu.',
            actionLabel: 'Pulihkan Pembelian',
            anchorIcon: LucideIcons.crown,
            onActionPressed: () => _showRestoreSnack(context),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(22.0),
              border: Border.all(color: colors.edge, width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.ink,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Icon(
                          LucideIcons.crown,
                          size: 16,
                          color: colors.paper,
                        ),
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space2),
                    Text(
                      'Detail Paket',
                      style: typo.body.copyWith(
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  expiryText,
                  style: typo.body.copyWith(fontSize: 13.0, color: colors.body),
                ),
                const SizedBox(height: 4.0),
                Text(
                  'Kamu bisa memulihkan pembelian jika mengganti perangkat atau reinstall aplikasi.',
                  style: typo.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                QfButton(
                  label: 'Pulihkan Pembelian',
                  variant: QfButtonVariant.secondary,
                  onPressed: () => _showRestoreSnack(context),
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

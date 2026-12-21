import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/design_system/trophy_palette.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../legal/presentation/pages/legal_page.dart';
import '../../domain/entities/billing_product.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/entities/subscription_plan.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/entitlement_state.dart';
import '../cubit/purchase_cubit.dart';
import '../cubit/purchase_state.dart';
import '../purchase_state_effects.dart';
import '../trial_availability.dart';
import '../cubit/subscription_plans_cubit.dart';
import '../cubit/subscription_plans_state.dart';
import '../widgets/plan_feature_icons.dart';
import '../widgets/plan_price_placeholder.dart';
import '../../../../core/errors/error_category.dart';
import '../../../../core/widgets/qf_error_view.dart';

/// Halaman penuh bertema gelap dengan transisi muncul dari bawah ke atas,
/// menampilkan pratinjau lencana eksklusif `Anggota Pro`, daftar fitur Pro
/// tunggal tanpa duplikasi, pemilih paket berdampingan, dan satu tombol CTA
/// putih tegas di dasar layar.
class SubscriptionPlansPage extends StatefulWidget {
  const SubscriptionPlansPage({super.key});

  @override
  State<SubscriptionPlansPage> createState() => _SubscriptionPlansPageState();
}

class _SubscriptionPlansPageState extends State<SubscriptionPlansPage> {
  late final SubscriptionPlansCubit _plansCubit;
  late final PurchaseCubit _purchaseCubit;
  StreamSubscription<SubscriptionPlansState>? _plansUpdates;
  String? _selectedPlanId;

  @override
  void initState() {
    super.initState();
    _plansCubit = getIt<SubscriptionPlansCubit>();
    _purchaseCubit = getIt<PurchaseCubit>();
    _plansUpdates = _plansCubit.stream.listen((state) {
      if (state is SubscriptionPlansLoaded) {
        _purchaseCubit.loadProducts(
          state.plans.map((plan) => plan.playStoreProductId),
        );
      }
    });
    _plansCubit.load(context.read<LocaleCubit>().state.code);
  }

  @override
  void dispose() {
    _plansUpdates?.cancel();
    _purchaseCubit.close();
    _plansCubit.close();
    super.dispose();
  }

  void _dismiss(BuildContext context) {
    Navigator.of(context).maybePop();
  }

  void _selectPlan(String planId) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPlanId = planId;
    });
  }

  List<SubscriptionPlan> _orderedPaidPlans(List<SubscriptionPlan> plans) {
    final paid = plans.where((plan) => !plan.isFree).toList()
      ..sort((a, b) {
        if (a.highlighted == b.highlighted) {
          return a.sortOrder.compareTo(b.sortOrder);
        }
        return a.highlighted ? -1 : 1;
      });
    return paid;
  }

  SubscriptionPlan? _resolveSelectedPlan(List<SubscriptionPlan> paidPlans) {
    if (paidPlans.isEmpty) return null;
    if (_selectedPlanId != null) {
      final matched = paidPlans
          .where((plan) => plan.id == _selectedPlanId)
          .firstOrNull;
      if (matched != null) return matched;
    }
    return paidPlans.where((plan) => plan.highlighted).firstOrNull ??
        paidPlans.where((plan) => plan.isYearly).firstOrNull ??
        paidPlans.first;
  }

  void _onSubscribeTap(BuildContext innerContext, SubscriptionPlan plan) {
    HapticFeedback.lightImpact();
    final productId = plan.playStoreProductId;
    if (productId == null || _purchaseCubit.productFor(productId) == null) {
      QfSnackBar.error(innerContext, innerContext.l10n.subStoreUnavailable);
      return;
    }
    _purchaseCubit.buy(productId);
  }

  /// Hasil pembelian ditangani helper bersama dengan halaman promo.
  void _onPurchaseState(BuildContext context, PurchaseState state) {
    if (state.status == PurchaseStatus.alreadyOwned) {
      unawaited(
        showAlreadyOwnedSubscriptionDialog(
          context,
          state.alreadyOwnedProductId,
        ),
      );
      return;
    }
    unawaited(handlePurchaseStateEffects(context, state));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PurchaseCubit, PurchaseState>(
      bloc: _purchaseCubit,
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onPurchaseState,
      child: Theme(
        data: QurafyTheme.dark,
        child: Builder(
          builder: (darkContext) {
            return BlocBuilder<EntitlementCubit, EntitlementState>(
              builder: (context, entitlementState) {
                return BlocBuilder<
                  SubscriptionPlansCubit,
                  SubscriptionPlansState
                >(
                  bloc: _plansCubit,
                  builder: (context, plansState) {
                    final paidPlans = plansState is SubscriptionPlansLoaded
                        ? _orderedPaidPlans(plansState.plans)
                        : const <SubscriptionPlan>[];
                    final selectedPlan = _resolveSelectedPlan(paidPlans);

                    return BlocBuilder<PurchaseCubit, PurchaseState>(
                      bloc: _purchaseCubit,
                      builder: (context, purchaseState) {
                        final selectedProduct = _purchaseCubit.productFor(
                          selectedPlan?.playStoreProductId,
                        );
                        // Dihitung di dalam builder ini supaya ikut rebuild saat
                        // produk Play selesai dimuat. Di builder luar nilainya
                        // ter-capture false sampai ada setState lain.
                        final trialAvailable = isTrialAvailable(
                          plans: paidPlans,
                          productFor: _purchaseCubit.productFor,
                          trialEligible:
                              entitlementState
                                  .entitlementOrNull
                                  ?.trialEligible ??
                              true,
                        );

                        return Scaffold(
                          backgroundColor: Theme.of(context)
                              .scaffoldBackgroundColor,
                          body: Column(
                            children: [
                              Expanded(
                                child: CustomScrollView(
                                  physics: const BouncingScrollPhysics(
                                    parent: AlwaysScrollableScrollPhysics(),
                                  ),
                                  slivers: [
                                    _PlansParallaxSliverAppBar(
                                      onClose: () => _dismiss(darkContext),
                                    ),
                                    SliverToBoxAdapter(
                                      child: SafeArea(
                                        top: false,
                                        bottom:
                                            selectedPlan == null ||
                                            entitlementState.isPro,
                                        child: Center(
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 480.0,
                                            ),
                                            child: entitlementState.isPro
                                                ? _ProStatusView(
                                                    entitlement:
                                                        entitlementState
                                                            .entitlementOrNull ??
                                                        Entitlement.free,
                                                    featureItems:
                                                        selectedPlan
                                                            ?.featureItems ??
                                                        const [],
                                                    featureKeys:
                                                        selectedPlan
                                                            ?.features ??
                                                        const [],
                                                  )
                                                : _PlansBodySwitch(
                                                    state: plansState,
                                                    paidPlans: paidPlans,
                                                    selectedPlan: selectedPlan,
                                                    storeProducts:
                                                        _purchaseCubit.products,
                                                    trialAvailable:
                                                        trialAvailable,
                                                    onSelectPlan: _selectPlan,
                                                    onRetry: () =>
                                                        _plansCubit.load(
                                                          context
                                                              .read<
                                                                LocaleCubit
                                                              >()
                                                              .state
                                                              .code,
                                                        ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!entitlementState.isPro &&
                                  selectedPlan != null)
                                Builder(
                                  builder: (scaffoldContext) =>
                                      _StickyPlanCheckoutBar(
                                        selectedPlan: selectedPlan,
                                        storeProduct: selectedProduct,
                                        showTrial: trialAvailable,
                                        isProcessing: purchaseState.isBusy,
                                        onSubscribeTap: () => _onSubscribeTap(
                                          scaffoldContext,
                                          selectedPlan,
                                        ),
                                      ),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// `SliverAppBar` penuh ber-efek parallax dengan foto pembaca (`hero-showing-mobile.jpg`).
class _PlansParallaxSliverAppBar extends StatelessWidget {
  final VoidCallback onClose;

  const _PlansParallaxSliverAppBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final topInset = MediaQuery.paddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final collapsedToolbarHeight = 64.0 * textScale.clamp(1.0, 1.35);
    final extraCopyRoom = ((textScale - 1.0).clamp(0.0, 1.2)) * 115.0;
    final expandedContentHeight =
        (screenHeight * 0.42).clamp(295.0, 370.0) + extraCopyRoom;
    final maxExtent = topInset + expandedContentHeight;
    final minExtent = topInset + collapsedToolbarHeight;

    return SliverAppBar(
      pinned: true,
      stretch: !disableAnimations,
      automaticallyImplyLeading: false,
      backgroundColor: colors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0.0,
      scrolledUnderElevation: 0.0,
      toolbarHeight: collapsedToolbarHeight,
      collapsedHeight: collapsedToolbarHeight,
      expandedHeight: expandedContentHeight,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: QurafySpacing.space2),
          child: _PlansCloseButton(onPressed: onClose),
        ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final currentHeight = constraints.biggest.height;
          final delta = (maxExtent - minExtent).clamp(1.0, double.infinity);
          final expandRatio = ((currentHeight - minExtent) / delta).clamp(
            0.0,
            1.0,
          );
          final collapseRatio = 1.0 - expandRatio;
          final expandedLeadOpacity = ((expandRatio - 0.30) / 0.70).clamp(
            0.0,
            1.0,
          );
          final collapsedBarOpacity = ((collapseRatio - 0.62) / 0.38).clamp(
            0.0,
            1.0,
          );
          final borderOpacity = ((collapseRatio - 0.85) / 0.15).clamp(0.0, 1.0);

          return Stack(
            fit: StackFit.expand,
            children: [
              FlexibleSpaceBar(
                collapseMode: disableAnimations
                    ? CollapseMode.pin
                    : CollapseMode.parallax,
                stretchModes: disableAnimations
                    ? const <StretchMode>[]
                    : const <StretchMode>[StretchMode.zoomBackground],
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 68.0 + extraCopyRoom),
                      child: Image.asset(
                        'assets/images/hero-showing-mobile.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.0, -0.82),
                        semanticLabel: context.l10n.subPlansHeroImageSemantics,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.paper.withValues(alpha: 0.26),
                            Colors.transparent,
                            colors.paper.withValues(alpha: 0.88),
                            colors.paper,
                          ],
                          stops: const [0.0, 0.30, 0.65, 0.82],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (collapseRatio > 0.0)
                IgnorePointer(
                  child: ColoredBox(
                    color: colors.paper.withValues(alpha: collapseRatio * 0.94),
                  ),
                ),
              if (expandedLeadOpacity > 0.0)
                Positioned(
                  left: QurafySpacing.space5,
                  right: QurafySpacing.space5,
                  bottom: QurafySpacing.space3,
                  child: IgnorePointer(
                    ignoring: expandedLeadOpacity < 0.2,
                    child: Opacity(
                      opacity: expandedLeadOpacity,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480.0),
                          child: const _ExpandedPlansHeroCopy(),
                        ),
                      ),
                    ),
                  ),
                ),
              if (collapsedBarOpacity > 0.0)
                Positioned(
                  top: topInset,
                  left: QurafySpacing.space5,
                  right: 64.0,
                  height: collapsedToolbarHeight,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: collapsedBarOpacity,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _ProBrandRow(
                                logoSize: 16.0,
                                fontSize: 14.0,
                                badgeSize: 8.5,
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                context.l10n.subPlansHeadline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typo.label.copyWith(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w500,
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (borderOpacity > 0.0)
                Positioned(
                  left: 0.0,
                  right: 0.0,
                  bottom: 0.0,
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: colors.edgeSoft.withValues(alpha: borderOpacity),
                      child: const SizedBox(height: 1.0),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Baris identitas merek Qurafy Pro dengan logo `assets/logo.png` dan wordmark.
class _ProBrandRow extends StatelessWidget {
  final double logoSize;
  final double fontSize;
  final double badgeSize;

  const _ProBrandRow({
    required this.logoSize,
    required this.fontSize,
    required this.badgeSize,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/logo.png',
          width: logoSize,
          height: logoSize,
          filterQuality: FilterQuality.medium,
          cacheWidth: (logoSize * 3.0).round(),
        ),
        const SizedBox(width: 7.0),
        QfQurafyProWordmark(
          fontSize: fontSize,
          textColor: colors.ink,
          badgeSize: badgeSize,
        ),
      ],
    );
  }
}

/// Pengantar editorial di puncak foto hero.
class _ExpandedPlansHeroCopy extends StatelessWidget {
  const _ExpandedPlansHeroCopy();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ProBrandRow(logoSize: 20.0, fontSize: 16.0, badgeSize: 9.5),
        const SizedBox(height: QurafySpacing.space2 + 2.0),
        Text(
          context.l10n.subPlansHeadline,
          style: typo.heading.copyWith(
            fontSize: 23.0,
            fontWeight: FontWeight.w700,
            color: colors.ink,
            height: 1.22,
            letterSpacing: -0.35,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          context.l10n.subPlansSubheadline,
          style: typo.body.copyWith(
            fontSize: 13.5,
            color: colors.muted,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

/// Tombol tutup bundar ringkas (visual 32dp, area sentuh penuh 48x48dp).
class _PlansCloseButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _PlansCloseButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: context.l10n.subPlansCloseSemantics,
      child: Tooltip(
        message: context.l10n.commonClose,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            width: 48.0,
            height: 48.0,
            child: Center(
              child: Material(
                color: colors.paper.withValues(alpha: 0.62),
                shape: CircleBorder(
                  side: BorderSide(
                    color: colors.faint.withValues(alpha: 0.65),
                    width: 1.0,
                  ),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  child: SizedBox(
                    width: 32.0,
                    height: 32.0,
                    child: Icon(LucideIcons.x, size: 15.0, color: colors.body),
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

/// Pengalih tampilan state katalog (memuat, kosong, gagal, atau siap tampil).
class _PlansBodySwitch extends StatelessWidget {
  final SubscriptionPlansState state;
  final List<SubscriptionPlan> paidPlans;
  final SubscriptionPlan? selectedPlan;
  final Map<String, BillingProduct> storeProducts;
  final bool trialAvailable;
  final ValueChanged<String> onSelectPlan;
  final VoidCallback onRetry;

  const _PlansBodySwitch({
    required this.state,
    required this.paidPlans,
    required this.selectedPlan,
    required this.storeProducts,
    required this.trialAvailable,
    required this.onSelectPlan,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      SubscriptionPlansLoaded()
          when paidPlans.isNotEmpty && selectedPlan != null =>
        _UnifiedPlansContent(
          allPlans: (state as SubscriptionPlansLoaded).plans,
          paidPlans: paidPlans,
          selectedPlan: selectedPlan!,
          storeProducts: storeProducts,
          trialAvailable: trialAvailable,
          onSelectPlan: onSelectPlan,
        ),
      SubscriptionPlansLoaded() => Padding(
        padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space8),
        child: _CatalogMessageView(
          title: context.l10n.subPlansCatalogEmptyTitle,
          message: context.l10n.subPlansCatalogEmptyBody,
          onRetry: onRetry,
        ),
      ),
      SubscriptionPlansError() => Padding(
        padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space8),
        child: QfErrorView(
          category: errorCategoryFromCode(null),
          onRetry: onRetry,
        ),
      ),
      _ => const Padding(
        padding: EdgeInsets.symmetric(vertical: QurafySpacing.space8),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
      ),
    };
  }
}

/// Pesan status kosong atau gagal beserta tombol coba lagi.
class _CatalogMessageView extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const _CatalogMessageView({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.packageX, size: 28.0, color: colors.muted),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            title,
            textAlign: TextAlign.center,
            style: typo.heading.copyWith(
              fontSize: 16.5,
              fontWeight: FontWeight.w600,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            message,
            textAlign: TextAlign.center,
            style: typo.body.copyWith(
              fontSize: 13.0,
              color: colors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          QfButton(
            onPressed: onRetry,
            variant: QfButtonVariant.secondary,
            size: QfButtonSize.md,
            label: context.l10n.commonRetry,
          ),
        ],
      ),
    );
  }
}

/// Konten terpadu Opsi 1: banner lencana eksklusif `Anggota Pro` beranimasi 3D,
/// daftar fitur Pro tunggal tanpa duplikasi, dan kartu pemilih paket berdampingan.
class _UnifiedPlansContent extends StatelessWidget {
  final List<SubscriptionPlan> allPlans;
  final List<SubscriptionPlan> paidPlans;
  final SubscriptionPlan selectedPlan;
  final Map<String, BillingProduct> storeProducts;
  final bool trialAvailable;
  final ValueChanged<String> onSelectPlan;

  const _UnifiedPlansContent({
    required this.allPlans,
    required this.paidPlans,
    required this.selectedPlan,
    required this.storeProducts,
    required this.trialAvailable,
    required this.onSelectPlan,
  });

  @override
  Widget build(BuildContext context) {
    final freePlan = allPlans.where((plan) => plan.isFree).firstOrNull;
    final featureSource = selectedPlan.featureItems.isNotEmpty
        ? selectedPlan
        : (paidPlans
                  .where((plan) => plan.featureItems.isNotEmpty)
                  .firstOrNull ??
              selectedPlan);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space3,
        QurafySpacing.space5,
        QurafySpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _ExclusiveProTrophyBanner(),
          const SizedBox(height: QurafySpacing.space6),
          QfSectionLabel(context.l10n.subPlansSectionCycle),
          const SizedBox(height: QurafySpacing.space3),
          _SideBySidePlanSelector(
            paidPlans: paidPlans,
            selectedPlanId: selectedPlan.id,
            storeProducts: storeProducts,
            trialAvailable: trialAvailable,
            onSelectPlan: onSelectPlan,
          ),
          if (featureSource.featureItems.isNotEmpty) ...[
            const SizedBox(height: QurafySpacing.space6),
            QfSectionLabel(context.l10n.subPlansSectionIncluded),
            const SizedBox(height: QurafySpacing.space3),
            _UnifiedProFeaturesCard(
              items: featureSource.featureItems,
              featureKeys: featureSource.features,
            ),
          ],
          if (freePlan != null) ...[
            const SizedBox(height: QurafySpacing.space4),
            _FreeBaselineStrip(planName: freePlan.displayName),
          ],
          const SizedBox(height: QurafySpacing.space5),
          const _PlansLegalFooter(),
        ],
      ),
    );
  }
}

/// Kartu `QfPlanSurface` tunggal yang menampilkan lencana koin emas 24K
/// `Anggota Pro` (`TrophyShape.sovereign`) via `QfProMedalBadge` bersama saat
/// pertama kali berlangganan.
class _ExclusiveProTrophyBanner extends StatefulWidget {
  const _ExclusiveProTrophyBanner();

  @override
  State<_ExclusiveProTrophyBanner> createState() =>
      _ExclusiveProTrophyBannerState();
}

class _ExclusiveProTrophyBannerState extends State<_ExclusiveProTrophyBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _revealController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );

  @override
  void initState() {
    super.initState();
    _revealController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _revealController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  void _replaySpin() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    HapticFeedback.selectionClick();
    _revealController.forward(from: 0.14);
  }

  @override
  Widget build(BuildContext context) {
    final typo = context.typography;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return QfPlanSurface(
      padding: EdgeInsets.zero,
      radius: 18.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.0),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _replaySpin,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18.0,
              vertical: 17.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _revealController,
                  builder: (context, _) {
                    final raw = reduceMotion ? 1.0 : _revealController.value;
                    final progress = ((raw - 0.14) / 0.86).clamp(0.0, 1.0);
                    return _SpinningSovereignProMedal(progress: progress);
                  },
                ),
                const SizedBox(width: 15.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 7.0,
                        runSpacing: 4.0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            context.l10n.subPlansProMemberTitle,
                            style: typo.body.copyWith(
                              fontSize: 15.0,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const _GoldGradientExclusiveBadge(),
                        ],
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        context.l10n.subPlansProMemberDesc,
                        style: typo.caption.copyWith(
                          fontSize: 12.0,
                          color: Colors.white.withValues(alpha: 0.68),
                          height: 1.38,
                        ),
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

/// Badge kecil "EKSKLUSIF" bergradasi emas metalik tegas dengan tepi berkilau.
class _GoldGradientExclusiveBadge extends StatelessWidget {
  const _GoldGradientExclusiveBadge();

  @override
  Widget build(BuildContext context) {
    final typo = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3C4), Color(0xFFF7C852), Color(0xFFD97706)],
          stops: [0.0, 0.48, 1.0],
        ),
        borderRadius: BorderRadius.circular(6.0),
        border: Border.all(
          color: TrophyPalette.legendaryRim.withValues(alpha: 0.65),
          width: 0.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x52F59E0B),
            blurRadius: 6.0,
            offset: Offset(0.0, 1.5),
          ),
        ],
      ),
      child: Text(
        context.l10n.subPlansExclusiveBadge,
        style: typo.label.copyWith(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF1F1102),
          letterSpacing: 0.5,
          height: 1.05,
        ),
      ),
    );
  }
}

/// Medali koin emas bergelombang halus (`sovereign`) melalui [QfProMedalBadge]
/// bersama yang berputar 3D satu putaran penuh pada sumbu Y dan memantulkan
/// sapuan kilau cahaya dengan kotak rasio `52:60` agar tidak terpotong.
class _SpinningSovereignProMedal extends StatelessWidget {
  static const double _medalSize = 54.0;
  static const double _medalHeight = _medalSize * 60.0 / 52.0;

  final double progress;

  const _SpinningSovereignProMedal({required this.progress});

  @override
  Widget build(BuildContext context) {
    final spin = Curves.easeOutCubic.transform(
      (progress / 0.72).clamp(0.0, 1.0),
    );
    final scale =
        0.72 +
        0.28 * Curves.easeOutBack.transform((progress / 0.62).clamp(0.0, 1.0));
    final shine = ((progress - 0.54) / 0.46).clamp(0.0, 1.0);

    Widget medal = const QfProMedalBadge(size: _medalSize);
    if (shine > 0.0 && shine < 1.0) {
      medal = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(-1.6 + shine * 3.2, -1.0),
          end: Alignment(-0.6 + shine * 3.2, 1.0),
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.62 * (1.0 - shine)),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bounds),
        child: medal,
      );
    }

    return SizedBox(
      width: _medalSize,
      height: _medalHeight,
      child: Transform.scale(
        scale: scale,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0016)
            ..rotateY(2.0 * math.pi * spin),
          child: medal,
        ),
      ),
    );
  }
}

/// Kartu tunggal berisi seluruh manfaat Qurafy Pro yang dikirim server.
class _UnifiedProFeaturesCard extends StatelessWidget {
  final List<PlanFeatureItem> items;
  final List<String> featureKeys;

  const _UnifiedProFeaturesCard({
    required this.items,
    required this.featureKeys,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return QfSurfaceCard(
      radius: 18.0,
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 6.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1.5),
                    child: Icon(
                      PlanFeatureIcons.forItem(
                        items[i],
                        featureKeys: featureKeys,
                      ),
                      size: 16.5,
                      color: colors.muted,
                    ),
                  ),
                  const SizedBox(width: 13.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          items[i].title,
                          style: typo.body.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: colors.ink,
                            height: 1.32,
                          ),
                        ),
                        if (items[i].subtitle != null) ...[
                          const SizedBox(height: 2.0),
                          Text(
                            items[i].subtitle!,
                            style: typo.caption.copyWith(
                              fontSize: 12.0,
                              color: colors.muted,
                              height: 1.38,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pemilih siklus paket berdampingan (2 kolom di layar normal, menumpuk rapi
/// pada layar ekstra sempit atau teks besar).
class _SideBySidePlanSelector extends StatelessWidget {
  final List<SubscriptionPlan> paidPlans;
  final String selectedPlanId;
  final Map<String, BillingProduct> storeProducts;
  final bool trialAvailable;
  final ValueChanged<String> onSelectPlan;

  const _SideBySidePlanSelector({
    required this.paidPlans,
    required this.selectedPlanId,
    required this.storeProducts,
    required this.trialAvailable,
    required this.onSelectPlan,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final stackVertically =
            paidPlans.length == 1 ||
            constraints.maxWidth < 330.0 ||
            textScale > 1.35;

        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < paidPlans.length; i++) ...[
                if (i > 0) const SizedBox(height: gap),
                _PlanChoiceTile(
                  plan: paidPlans[i],
                  storeProduct: storeProducts[paidPlans[i].playStoreProductId],
                  trialAvailable: trialAvailable,
                  selected: paidPlans[i].id == selectedPlanId,
                  onTap: () => onSelectPlan(paidPlans[i].id),
                ),
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < paidPlans.length; i += 2) {
          if (i > 0) rows.add(const SizedBox(height: gap));
          final first = paidPlans[i];
          final second = i + 1 < paidPlans.length ? paidPlans[i + 1] : null;
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _PlanChoiceTile(
                      plan: first,
                      storeProduct: storeProducts[first.playStoreProductId],
                      trialAvailable: trialAvailable,
                      selected: first.id == selectedPlanId,
                      onTap: () => onSelectPlan(first.id),
                    ),
                  ),
                  if (second != null) ...[
                    const SizedBox(width: gap),
                    Expanded(
                      child: _PlanChoiceTile(
                        plan: second,
                        storeProduct: storeProducts[second.playStoreProductId],
                        trialAvailable: trialAvailable,
                        selected: second.id == selectedPlanId,
                        onTap: () => onSelectPlan(second.id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

/// Kartu pilihan siklus paket: tepi putih halus & indikator centang putih saat
/// dipilih, netral tenang saat tidak dipilih.
class _PlanChoiceTile extends StatelessWidget {
  final SubscriptionPlan plan;
  final BillingProduct? storeProduct;
  final bool trialAvailable;
  final bool selected;
  final VoidCallback onTap;

  const _PlanChoiceTile({
    required this.plan,
    required this.selected,
    required this.onTap,
    this.storeProduct,
    this.trialAvailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final l10n = context.l10n;
    final isBestValue = plan.highlighted || plan.isYearly;
    // Harga dari toko bila sudah dimuat; placeholder hanya jaring pengaman.
    final price = storeProduct?.price ?? planPricePlaceholder(plan) ?? '-';
    final hasFreeTrial =
        trialAvailable && (storeProduct?.hasFreeTrial ?? false);
    // Harga pembanding disembunyikan saat trial: angka placeholder bisa
    // menyesatkan di samping offer gratis.
    final strikePrice = trialAvailable
        ? null
        : planStrikePricePlaceholder(plan);
    final period = localizedPlanPeriodLabel(context, plan);
    final bgColor = selected
        ? Color.alphaBlend(Colors.white.withValues(alpha: 0.04), colors.surface)
        : colors.surface;
    final borderColor = selected
        ? Colors.white.withValues(alpha: 0.72)
        : colors.edgeSoft;

    return Semantics(
      selected: selected,
      button: true,
      label: l10n.subPlanSemantics(plan.displayName, price, period),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: AnimatedContainer(
              duration: QurafyTheme.motionFast,
              curve: Curves.easeOut,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(18.0),
                border: Border.all(
                  color: borderColor,
                  width: selected ? 1.4 : 1.0,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18.0),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 18.0, 16.0, 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                plan.displayName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: typo.label.copyWith(
                                  fontSize: 13.0,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected ? colors.ink : colors.body,
                                  height: 1.25,
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            _PlanCheckCircle(selected: selected),
                          ],
                        ),
                        const SizedBox(height: 14.0),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 3.0,
                              runSpacing: 2.0,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                Text(
                                  price,
                                  style: typo.heading.copyWith(
                                    fontSize: 20.5,
                                    fontWeight: FontWeight.w700,
                                    color: colors.ink,
                                    letterSpacing: -0.6,
                                    height: 1.05,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 1.5),
                                  child: Text(
                                    '/$period',
                                    style: typo.caption.copyWith(
                                      fontSize: 11.5,
                                      color: colors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5.0),
                            Wrap(
                              spacing: 6.0,
                              runSpacing: 2.0,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (hasFreeTrial)
                                  Text(
                                    l10n.subFreeTrialBadge,
                                    style: typo.caption.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.accent,
                                    ),
                                  ),
                                if (strikePrice != null)
                                  Text(
                                    strikePrice,
                                    style: typo.caption.copyWith(
                                      fontSize: 11.5,
                                      color: colors.faint,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: colors.faint,
                                    ),
                                  ),
                                Text(
                                  plan.isYearly
                                      ? l10n.subBilling12Months
                                      : l10n.subBillingMonthlyFlex,
                                  style: typo.caption.copyWith(
                                    fontSize: 11.5,
                                    color: colors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (isBestValue)
            Positioned(
              top: 0.0,
              left: 14.0,
              child: _BestValueEdgePill(active: selected),
            ),
        ],
      ),
    );
  }
}

/// Lencana kecil "Hemat 43%" di tepi atas kartu tahunan.
class _BestValueEdgePill extends StatelessWidget {
  final bool active;

  const _BestValueEdgePill({required this.active});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return AnimatedContainer(
      duration: QurafyTheme.motionFast,
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: active
            ? Color.alphaBlend(colors.accentSoft, colors.surface)
            : colors.edgeSoft,
        borderRadius: BorderRadius.circular(999.0),
        border: Border.all(
          color: active ? colors.accent.withValues(alpha: 0.45) : colors.edge,
          width: 1.0,
        ),
      ),
      child: Text(
        context.l10n.subSave43,
        style: typo.caption.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: active ? colors.accent : colors.muted,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Lingkaran centang putih bersih untuk menandai kartu paket yang sedang aktif.
class _PlanCheckCircle extends StatelessWidget {
  final bool selected;

  const _PlanCheckCircle({required this.selected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedContainer(
      duration: QurafyTheme.motionFast,
      curve: Curves.easeOut,
      width: 20.0,
      height: 20.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? Colors.white : Colors.transparent,
        border: Border.all(
          color: selected ? Colors.white : colors.faint,
          width: 1.3,
        ),
      ),
      child: selected
          ? const Icon(LucideIcons.check, size: 12.0, color: Color(0xFF0A0A0A))
          : null,
    );
  }
}

/// Baris tenang yang menegaskan paket dasar Gratis tetap aktif tanpa biaya.
class _FreeBaselineStrip extends StatelessWidget {
  final String planName;

  const _FreeBaselineStrip({required this.planName});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 11.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.check, size: 14.5, color: colors.muted),
          const SizedBox(width: 10.0),
          Expanded(
            child: Text(
              context.l10n.subFreeStripText(planName),
              style: typo.caption.copyWith(
                fontSize: 12.0,
                color: colors.muted,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keterangan harga contoh dan tautan dokumen legal di dasar konten.
class _PlansLegalFooter extends StatelessWidget {
  const _PlansLegalFooter();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4.0,
          children: [
            Text(
              l10n.subShowingPrefix,
              style: typo.caption.copyWith(fontSize: 11.5, color: colors.faint),
            ),
            Text(
              l10n.subPriceNotice,
              style: typo.caption.copyWith(fontSize: 11.5, color: colors.faint),
            ),
            Text(
              l10n.subUntilStoreActive,
              style: typo.caption.copyWith(fontSize: 11.5, color: colors.faint),
            ),
          ],
        ),
        const SizedBox(height: 2.0),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4.0,
          children: [
            _FooterLegalButton(
              label: l10n.subTermsLink,
              onTap: () => GoRouter.maybeOf(context)?.push(LegalPage.termsPath),
            ),
            Text(
              '·',
              style: typo.caption.copyWith(fontSize: 12.0, color: colors.faint),
            ),
            _FooterLegalButton(
              label: l10n.subPrivacyLink,
              onTap: () =>
                  GoRouter.maybeOf(context)?.push(LegalPage.privacyPath),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tombol tautan dokumen legal ringkas dengan area sentuh minimum >= 44dp.
class _FooterLegalButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FooterLegalButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: colors.muted,
        minimumSize: const Size(48.0, 44.0),
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: typo.caption.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: colors.muted,
          decoration: TextDecoration.underline,
          decorationColor: colors.faint,
        ),
      ),
    );
  }
}

/// Bilah bawah *sticky* dengan satu tombol CTA putih solid (`QfButtonVariant.light`)
/// yang mengikuti siklus paket yang sedang dipilih.
class _StickyPlanCheckoutBar extends StatelessWidget {
  final SubscriptionPlan selectedPlan;
  final BillingProduct? storeProduct;
  final bool showTrial;
  final bool isProcessing;
  final VoidCallback onSubscribeTap;

  const _StickyPlanCheckoutBar({
    required this.selectedPlan,
    required this.onSubscribeTap,
    this.storeProduct,
    this.showTrial = false,
    this.isProcessing = false,
  });

  String _ctaLabel(BuildContext context) {
    final l10n = context.l10n;
    if (showTrial) return l10n.subPromoTrialCta;
    final price = storeProduct?.price ?? planPricePlaceholder(selectedPlan);
    final cycle = selectedPlan.isYearly
        ? l10n.subCycleYearly
        : l10n.subCycleMonthly;
    if (price != null) {
      return l10n.subSubscribeCtaWithPrice(cycle, price);
    }
    return l10n.subStartPlanCta(selectedPlan.displayName);
  }

  /// Ringkasan paket dan tagihan berikutnya. Harga hanya dari toko; tanpa
  /// produk, baris ini tidak ditampilkan sama sekali.
  String? _summary(BuildContext context) {
    final product = storeProduct;
    if (product == null) return null;
    final l10n = context.l10n;
    final period = localizedPlanPeriodLabel(context, selectedPlan);
    return showTrial
        ? l10n.subPromoSummaryTrial(
            selectedPlan.displayName,
            product.price,
            period,
          )
        : l10n.subPromoSummaryChargeNow(
            selectedPlan.displayName,
            product.price,
            period,
          );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final summary = _summary(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space3,
        QurafySpacing.space5,
        QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(top: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (summary != null) ...[
                  Text(
                    summary,
                    textAlign: TextAlign.center,
                    style: typo.caption.copyWith(
                      fontSize: 12.0,
                      color: colors.muted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                ],
                QfButton(
                  label: _ctaLabel(context),
                  onPressed: isProcessing ? null : onSubscribeTap,
                  variant: QfButtonVariant.light,
                  size: QfButtonSize.lg,
                  expand: true,
                ),
                const SizedBox(height: 8.0),
                Text(
                  context.l10n.subCancelAnytimeStore,
                  textAlign: TextAlign.center,
                  style: typo.caption.copyWith(
                    fontSize: 11.5,
                    color: colors.muted,
                    height: 1.35,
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

/// Tampilan ringkasan paket apabila pengguna yang membuka halaman sudah berstatus Pro.
class _ProStatusView extends StatelessWidget {
  final Entitlement entitlement;
  final List<PlanFeatureItem> featureItems;
  final List<String> featureKeys;

  const _ProStatusView({
    required this.entitlement,
    this.featureItems = const [],
    this.featureKeys = const [],
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final l10n = context.l10n;
    final expiryText = entitlement.expiresAt != null
        ? l10n.subActiveUntil(_formatDate(context, entitlement.expiresAt!))
        : l10n.subFoundingAccessForever;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space4,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QfSurfaceCard(
            padding: const EdgeInsets.all(QurafySpacing.space5),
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
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.subProActiveHeading,
                            style: typo.label.copyWith(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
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
                if (featureItems.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Divider(
                      height: 1.0,
                      thickness: 1.0,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  Column(
                    children: [
                      for (var i = 0; i < featureItems.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12.0),
                        _ProBenefitRow(
                          icon: PlanFeatureIcons.forItem(
                            featureItems[i],
                            featureKeys: featureKeys,
                          ),
                          title: featureItems[i].title,
                          subtitle: featureItems[i].subtitle,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(BuildContext context, DateTime dt) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMMMd(locale).format(dt);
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

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2.0),
          child: Icon(icon, size: 15.5, color: colors.muted),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: typo.label.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: colors.ink,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1.5),
                Text(
                  subtitle!,
                  style: typo.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../legal/presentation/pages/legal_page.dart';
import '../../domain/entities/billing_product.dart';
import '../../domain/entities/subscription_plan.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/entitlement_state.dart';
import '../cubit/purchase_cubit.dart';
import '../cubit/purchase_state.dart';
import '../cubit/subscription_plans_cubit.dart';
import '../cubit/subscription_plans_state.dart';
import '../purchase_state_effects.dart';
import '../trial_availability.dart';
import '../widgets/plan_price_placeholder.dart';

/// Data satu kartu ulasan pembaca Qurafy.
class ProAppReviewItem {
  final String quote;
  final String authorLabel;
  final String roleLabel;
  final String initials;
  final int rating;
  final bool isPlaceholder;

  const ProAppReviewItem({
    required this.quote,
    required this.authorLabel,
    this.roleLabel = 'Pembaca Qurafy',
    required this.initials,
    this.rating = 5,
    this.isPlaceholder = false,
  }) : assert(rating >= 1 && rating <= 5);
}

/// Daftar ulasan pembaca Qurafy. Disiapkan agar dapat dikomentari atau diganti
/// dengan ulasan resmi toko aplikasi saat rilis produksi.
const List<ProAppReviewItem> kPlaceholderAppReviews = [
  ProAppReviewItem(
    quote: 'Alhamdulillah Qurafy membantu saya menyelesaikan target khatam Al-Qur\'an harian dan menjaga kebiasaan tilawah tetap konsisten.',
    authorLabel: 'Fahmi Dwi',
    roleLabel: 'Target Khatam 30 Hari',
    initials: 'FD',
    rating: 5,
  ),
  ProAppReviewItem(
    quote: 'Fitur Khatam Bareng sangat memudahkan koordinasi grup pengajian kami. Pembagian juz otomatis dan progres tiap anggota langsung terlihat rapi.',
    authorLabel: 'Ahmad Fauzan',
    roleLabel: 'Koordinator Khatam Bareng',
    initials: 'AF',
    rating: 5,
  ),
  ProAppReviewItem(
    quote: 'Saat jadwal kerja padat, rencana bisa dijeda tanpa menghapus riwayat bacaan sebelumnya. Rekap mingguannya juga bikin semangat lanjut.',
    authorLabel: 'Nabila Rahma',
    roleLabel: 'Pengguna Qurafy Pro',
    initials: 'NR',
    rating: 5,
  ),
];

List<ProAppReviewItem> _localizedPlaceholderReviews(BuildContext context) {
  final l10n = context.l10n;
  return [
    ProAppReviewItem(
      quote: l10n.subReview1Quote,
      authorLabel: 'Fahmi Dwi',
      roleLabel: l10n.subReview1Role,
      initials: 'FD',
      rating: 5,
    ),
    ProAppReviewItem(
      quote: l10n.subReview2Quote,
      authorLabel: 'Ahmad Fauzan',
      roleLabel: l10n.subReview2Role,
      initials: 'AF',
      rating: 5,
    ),
    ProAppReviewItem(
      quote: l10n.subReview3Quote,
      authorLabel: 'Nabila Rahma',
      roleLabel: l10n.subReview3Role,
      initials: 'NR',
      rating: 5,
    ),
  ];
}

/// Satu entri ringkas pada kisi 3x3 kemampuan Qurafy Pro.
///
/// Dirujuk langsung dari daftar kemampuan resmi paket Pro (`docs/api-contract.md`
/// §9.1.1 & §9.1.3) agar pemindaian di layar pengantar cukup satu tatapan tanpa
/// subjudul panjang yang membebani ruang baca.
class _ProGridFeature {
  final IconData icon;
  final String label;

  const _ProGridFeature({required this.icon, required this.label});
}

List<_ProGridFeature> _localizedProNineFeatures(BuildContext context) {
  final l10n = context.l10n;
  return [
    _ProGridFeature(
      icon: LucideIcons.infinity,
      label: l10n.subGridUnlimitedPause,
    ),
    _ProGridFeature(icon: LucideIcons.users, label: l10n.subGridGroupKhatam),
    _ProGridFeature(
      icon: LucideIcons.chartColumn,
      label: l10n.subGridAnalytics,
    ),
    _ProGridFeature(
      icon: LucideIcons.calendarRange,
      label: l10n.subGridWeeklyRecap,
    ),
    _ProGridFeature(
      icon: LucideIcons.bellRing,
      label: l10n.subGridSmartReminders,
    ),
    _ProGridFeature(icon: LucideIcons.clock, label: l10n.subGridCustomHour),
    _ProGridFeature(icon: LucideIcons.download, label: l10n.subGridCsvExport),
    _ProGridFeature(icon: LucideIcons.image, label: l10n.subGridShareStyles),
    _ProGridFeature(
      icon: LucideIcons.headphones,
      label: l10n.subGridBackgroundAudio,
    ),
  ];
}

/// Layar pengantar Qurafy PRO yang tampil setelah login dan izin lokasi.
///
/// Design Read: post-onboarding editorial upgrade screen for Muslim Quran
/// readers, in calm editorial dark-neutral language with restrained emerald
/// accent, dial ENERGY 2 / RHYTHM 3 / MOTION 3.
///
/// Alasan keputusan desain (R-31, `docs/design-system.md` §2, §3, §9.5, §11):
/// - Tema `QurafyTheme.dark` netral: kanvas hitam `paper` menyatu alami dengan
///   bagian bawah foto `group-arab-mobile.jpg`; aksen hijau (`accent`) dibatasi
///   hanya pada lencana wordmark `PRO`, kartu paket yang sedang aktif dipilih
///   pengguna (`selected`), dan tombol utama pembelian (`Berlangganan Pro` atau CTA trial) yang membuka alur Play.
/// - `CustomScrollView` penuh dengan `SliverAppBar(pinned: true)` ber-efek
///   parallax (`MOTION 3`): foto di puncak memendek halus menjadi bar tipis
///   (`Qurafy PRO` + tombol tutup `X`), sementara judul, deskripsi, kisi 3x3,
///   kartu misi, dan pilihan paket mengalir bersama sebagai satu kesatuan sliver
///   yang leluasa di layar (R-03, R-19).
/// - Tombol tutup dibuat kecil dan tenang secara visual (lingkaran 32dp dengan
///   ikon 15dp) di dalam area sentuh penuh 48x48dp (R-03).
/// - Kisi kemampuan 3x3 bersekat garis tipis dalam satu bingkai `surface` untuk
///   9 kemampuan resmi Pro, otomatis turun ke 2 atau 1 kolom di layar sempit.
/// - Pemilih paket Pro disusun berdampingan kiri-kanan (2 kolom sejajar tinggi):
///   aksen hijau lembut pada garis tepi, lencana `Lebih hemat`, dan tanda centang
///   mengikuti kartu mana pun yang sedang `selected`, sedangkan kartu yang tidak
///   dipilih kembali netral (`surface` + `edge`) agar fokus pilihan tunggal jelas
///   dan dilengkapi tautan `Syarat & Ketentuan` serta `Kebijakan Privasi` (R-03,
///   R-05, R-09, R-24, R-26, R-31).
class ProPromotionPage extends StatefulWidget {
  final VoidCallback? onDismiss;
  final List<ProAppReviewItem> reviews;

  const ProPromotionPage({
    super.key,
    this.onDismiss,
    this.reviews = kPlaceholderAppReviews,
  });

  @override
  State<ProPromotionPage> createState() => _ProPromotionPageState();
}

class _ProPromotionPageState extends State<ProPromotionPage> {
  late final SubscriptionPlansCubit _plansCubit;
  String? _selectedPlanId;

  @override
  void initState() {
    super.initState();
    _plansCubit = getIt<SubscriptionPlansCubit>();
    _plansCubit.load(context.read<LocaleCubit>().state.code);
  }

  @override
  void dispose() {
    _plansCubit.close();
    super.dispose();
  }

  void _finish() {
    final onDismiss = widget.onDismiss;
    if (onDismiss != null) {
      onDismiss();
    } else {
      context.go(AppRouter.dashboardPath);
    }
  }

  void _selectPlan(String planId) {
    setState(() {
      _selectedPlanId = planId;
    });
  }

  /// Memulai pembelian dari plan aktif. Sama seperti halaman paket: produk
  /// harus sudah dimuat dari toko, dan hanya cubit pembelian yang memulai alur.
  void _onStartTrialTap(BuildContext innerContext, SubscriptionPlan? plan) {
    final productId = plan?.playStoreProductId;
    final purchaseCubit = innerContext.read<PurchaseCubit>();
    if (productId == null || purchaseCubit.productFor(productId) == null) {
      QfSnackBar.error(innerContext, innerContext.l10n.subStoreUnavailable);
      return;
    }
    purchaseCubit.buy(productId);
  }

  /// Efek pembelian dipakai bersama halaman paket; setelah entitlement dan
  /// overlay lencana selesai, promo menutup diri ke beranda.
  Future<void> _onPurchaseState(
    BuildContext listenerContext,
    PurchaseState state,
  ) async {
    if (state.status == PurchaseStatus.alreadyOwned) {
      await showAlreadyOwnedSubscriptionDialog(
        listenerContext,
        state.alreadyOwnedProductId,
      );
      return;
    }
    await handlePurchaseStateEffects(listenerContext, state);
    if (state.status != PurchaseStatus.success || !mounted) return;
    context.go(AppRouter.dashboardPath);
  }

  SubscriptionPlan? _resolveActivePlan(SubscriptionPlansState state) {
    if (state is! SubscriptionPlansLoaded) return null;
    final paid = state.plans.where((plan) => !plan.isFree).toList();
    if (paid.isEmpty) return null;

    if (_selectedPlanId != null) {
      final matched = paid
          .where((plan) => plan.id == _selectedPlanId)
          .firstOrNull;
      if (matched != null) return matched;
    }

    return paid.where((plan) => plan.highlighted).firstOrNull ??
        paid.where((plan) => plan.isYearly).firstOrNull ??
        paid.first;
  }

  @override
  Widget build(BuildContext context) {
    // Satu-satunya sumber kebenaran adalah cubit yang dipasang akar aplikasi
    // (bukan instance baru dari DI). Pengguna Pro yang lolos ke rute ini lewat
    // deep link langsung dikembalikan ke beranda.
    final entitlement = context.read<EntitlementCubit?>()?.state;
    if (entitlement?.isPro ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(AppRouter.dashboardPath);
      });
      return const SizedBox.shrink();
    }

    return BlocProvider<PurchaseCubit>(
      create: (_) => getIt<PurchaseCubit>(),
      child: BlocListener<PurchaseCubit, PurchaseState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: _onPurchaseState,
        child: Theme(
          data: QurafyTheme.dark,
          child: Builder(
            builder: (darkContext) {
              return BlocProvider<SubscriptionPlansCubit>.value(
                value: _plansCubit,
                child: BlocListener<SubscriptionPlansCubit, SubscriptionPlansState>(
                  listenWhen: (previous, current) =>
                      current is SubscriptionPlansLoaded,
                  listener: (listenerContext, state) {
                    if (state is SubscriptionPlansLoaded) {
                      listenerContext.read<PurchaseCubit>().loadProducts(
                        state.plans.map((plan) => plan.playStoreProductId),
                      );
                    }
                  },
                  child: BlocBuilder<SubscriptionPlansCubit, SubscriptionPlansState>(
                    builder: (blocContext, plansState) {
                      final activePlan = _resolveActivePlan(plansState);

                      return BlocBuilder<PurchaseCubit, PurchaseState>(
                        builder: (purchaseContext, purchaseState) {
                          final activeProduct = purchaseContext
                              .read<PurchaseCubit>()
                              .productFor(activePlan?.playStoreProductId);
                          final trialEligible =
                              purchaseContext
                                  .read<EntitlementCubit?>()
                                  ?.current
                                  .trialEligible ??
                              true;
                          final trialAvailable = isTrialAvailable(
                            plans: plansState is SubscriptionPlansLoaded
                                ? plansState.plans
                                : const <SubscriptionPlan>[],
                            productFor: purchaseContext
                                .read<PurchaseCubit>()
                                .productFor,
                            trialEligible: trialEligible,
                          );
                          final l10n = purchaseContext.l10n;
                          // Harga wajib dari toko; tanpa produk, ringkasan
                          // disembunyikan alih-alih memakai placeholder.
                          // Tanpa trial, harga harus terlihat di tombol seperti
                          // halaman paket. Tanpa produk toko, jangan mengarang
                          // harga: jatuh ke label netral.
                          final ctaLabel = trialAvailable
                              ? l10n.subPromoTrialCta
                              : activePlan == null || activeProduct == null
                              ? l10n.subPromoSubscribeCta
                              : l10n.subSubscribeCtaWithPrice(
                                  activePlan.isYearly
                                      ? l10n.subCycleYearly
                                      : l10n.subCycleMonthly,
                                  activeProduct.price,
                                );
                          String? planSummary;
                          if (activePlan != null && activeProduct != null) {
                            final period = localizedPlanPeriodLabel(
                              purchaseContext,
                              activePlan,
                            );
                            planSummary = trialAvailable
                                ? l10n.subPromoSummaryTrial(
                                    activePlan.displayName,
                                    activeProduct.price,
                                    period,
                                  )
                                : l10n.subPromoSummaryChargeNow(
                                    activePlan.displayName,
                                    activeProduct.price,
                                    period,
                                  );
                          }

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
                                      _FullParallaxSliverAppBar(
                                        onClose: _finish,
                                      ),
                                      SliverToBoxAdapter(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    QurafySpacing.space5,
                                                    QurafySpacing.space4,
                                                    QurafySpacing.space5,
                                                    0.0,
                                                  ),
                                              child: Center(
                                                child: ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                        maxWidth: 480.0,
                                                      ),
                                                  child:
                                                      const _ProNineGridSection(),
                                                ),
                                              ),
                                            ),
                                            if (widget.reviews.isNotEmpty) ...[
                                              const SizedBox(
                                                height: QurafySpacing.space8,
                                              ),
                                              _ReaderReviewsSection(
                                                reviews:
                                                    identical(
                                                      widget.reviews,
                                                      kPlaceholderAppReviews,
                                                    )
                                                    ? _localizedPlaceholderReviews(
                                                        darkContext,
                                                      )
                                                    : widget.reviews,
                                              ),
                                            ],
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    QurafySpacing.space5,
                                                    QurafySpacing.space8,
                                                    QurafySpacing.space5,
                                                    QurafySpacing.space6,
                                                  ),
                                              child: Center(
                                                child: ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                        maxWidth: 480.0,
                                                      ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .stretch,
                                                    children: [
                                                      const _SupportMissionCard(),
                                                      const SizedBox(
                                                        height: QurafySpacing
                                                            .space8,
                                                      ),
                                                      _CleanPlanPickerSection(
                                                        state: plansState,
                                                        selectedPlanId:
                                                            activePlan?.id,
                                                        onSelectPlan:
                                                            _selectPlan,
                                                        productFor:
                                                            purchaseContext
                                                                .read<
                                                                  PurchaseCubit
                                                                >()
                                                                .productFor,
                                                        trialAvailable:
                                                            trialAvailable,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _BottomActionDock(
                                  label: ctaLabel,
                                  summary: planSummary,
                                  isBusy: purchaseState.isBusy,
                                  onPrimaryTap: () => _onStartTrialTap(
                                    purchaseContext,
                                    activePlan,
                                  ),
                                  onSkipTap: _finish,
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// `SliverAppBar` penuh dengan foto ber-efek parallax (`CollapseMode.parallax`)
/// dan blok wordmark + judul + deskripsi di dalamnya saat terbuka penuh. Ketika
/// digulir ke atas, sliver memendek halus menjadi bar `64dp` berisi wordmark
/// `Qurafy PRO`, subjudul satu baris, dan tombol tutup `X` di puncak layar.
class _FullParallaxSliverAppBar extends StatelessWidget {
  final VoidCallback onClose;

  const _FullParallaxSliverAppBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final topInset = MediaQuery.paddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final collapsedToolbarHeight = (64.0 * textScale.clamp(1.0, 1.35));
    final extraCopyRoom = ((textScale - 1.0).clamp(0.0, 1.2)) * 135.0;
    final expandedContentHeight =
        (screenHeight * 0.46).clamp(335.0, 410.0) + extraCopyRoom;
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
          child: _CloseIconButton(onPressed: onClose),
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
                      padding: EdgeInsets.only(bottom: 84.0 + extraCopyRoom),
                      child: Image.asset(
                        'assets/images/group-arab-mobile.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.0, -0.35),
                        semanticLabel: context.l10n.subPromoHeroSemantics,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.paper.withValues(alpha: 0.30),
                            Colors.transparent,
                            colors.paper.withValues(alpha: 0.90),
                            colors.paper,
                          ],
                          stops: const [0.0, 0.28, 0.64, 0.78],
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
                          child: const _ExpandedHeroCopy(),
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
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/logo.png',
                                    width: 16.0,
                                    height: 16.0,
                                    filterQuality: FilterQuality.medium,
                                    cacheWidth: 48,
                                  ),
                                  const SizedBox(width: 7.0),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: QfQurafyProWordmark(
                                        fontSize: 14.0,
                                        textColor: colors.ink,
                                        badgeSize: 8.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                context.l10n.subPromoHeadline,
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

/// Susunan wordmark, judul, dan pengantar di puncak lembar konten sliver.
class _ExpandedHeroCopy extends StatelessWidget {
  const _ExpandedHeroCopy();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/logo.png',
              width: 20.0,
              height: 20.0,
              filterQuality: FilterQuality.medium,
              cacheWidth: 60,
            ),
            const SizedBox(width: 7.0),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: QfQurafyProWordmark(
                  fontSize: 16.0,
                  textColor: colors.ink,
                  badgeSize: 10.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space2 + 2.0),
        Text(
          context.l10n.subPromoHeadline,
          style: typo.heading.copyWith(
            fontSize: 23.0,
            fontWeight: FontWeight.w700,
            color: colors.ink,
            height: 1.22,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          context.l10n.subPromoSubheadline,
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

/// Tombol tutup bundar yang ringkas secara visual (lingkaran 32dp, ikon 15dp)
/// namun tetap membungkus area sentuh penuh 48x48dp untuk aksesibilitas sentuh.
class _CloseIconButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CloseIconButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: context.l10n.subPromoCloseSemantics,
      child: Tooltip(
        message: context.l10n.subPromoLaterTooltip,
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

/// Bagian "Yang terbuka di paket Pro" yang ringkas dalam susunan matriks 3x3
/// bersekat garis tipis di dalam satu bingkai `surface` tanpa kartu berulang.
class _ProNineGridSection extends StatelessWidget {
  const _ProNineGridSection();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final features = _localizedProNineFeatures(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.subPromoGridHeading,
          style: typo.heading.copyWith(
            fontSize: 15.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        LayoutBuilder(
          builder: (context, constraints) {
            final int columns;
            if (constraints.maxWidth < 260.0 || textScale > 1.65) {
              columns = 1;
            } else if (constraints.maxWidth < 310.0 || textScale > 1.3) {
              columns = 2;
            } else {
              columns = 3;
            }

            final rows = <Widget>[];
            for (var i = 0; i < features.length; i += columns) {
              final slice = features.skip(i).take(columns).toList();
              rows.add(
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c < columns; c++) ...[
                        if (c > 0)
                          VerticalDivider(
                            width: 1.0,
                            thickness: 1.0,
                            color: colors.edgeSoft,
                          ),
                        Expanded(
                          child: c < slice.length
                              ? _ProGridCell(feature: slice[c])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              );
              if (i + columns < features.length) {
                rows.add(
                  Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
                );
              }
            }

            return Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(18.0),
                border: Border.all(color: colors.edgeSoft, width: 1.0),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Satu sel ringkas di dalam kisi 3x3: ikon garis `muted` dan nama singkat
/// kemampuan dalam teks `body` tanpa subjudul panjang atau warna hijau.
class _ProGridCell extends StatelessWidget {
  final _ProGridFeature feature;

  const _ProGridCell({required this.feature});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 14.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(feature.icon, size: 18.0, color: colors.muted),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            feature.label,
            textAlign: TextAlign.center,
            style: typo.label.copyWith(
              fontSize: 12.0,
              fontWeight: FontWeight.w500,
              color: colors.body,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bagian ulasan pembaca dalam deret horizontal modern yang bersih tanpa teks
/// penanda dummy, dilengkapi bintang kuning (`#FACC15`) sesuai permintaan.
class _ReaderReviewsSection extends StatelessWidget {
  final List<ProAppReviewItem> reviews;

  const _ReaderReviewsSection({required this.reviews});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth = (screenWidth * 0.80).clamp(240.0, 304.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space5),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  context.l10n.subPromoReviewsHeading,
                  style: typo.heading.copyWith(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space5),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < reviews.length; i++) ...[
                  SizedBox(
                    width: cardWidth,
                    child: _ModernReviewCard(item: reviews[i]),
                  ),
                  if (i < reviews.length - 1)
                    const SizedBox(width: QurafySpacing.space3),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu ulasan pembaca dengan bintang kuning (`#FACC15`), aksen ikon kutip
/// lembut, kutipan bersih, serta avatar inisial + nama & peran di bagian dasar.
class _ModernReviewCard extends StatelessWidget {
  static const Color _kYellowStarColor = Color(0xFFFACC15);

  final ProAppReviewItem item;

  const _ModernReviewCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    label: context.l10n.subReviewRatingSemantics(item.rating),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(5, (index) {
                        final filled = index < item.rating;
                        return Padding(
                          padding: const EdgeInsets.only(right: 2.0),
                          child: Icon(
                            Icons.star_rounded,
                            size: 16.0,
                            color: filled ? _kYellowStarColor : colors.edge,
                          ),
                        );
                      }),
                    ),
                  ),
                  Icon(LucideIcons.quote, size: 14.0, color: colors.edge),
                ],
              ),
              const SizedBox(height: QurafySpacing.space3),
              Text(
                item.quote,
                style: typo.body.copyWith(
                  fontSize: 13.0,
                  color: colors.body,
                  height: 1.5,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: QurafySpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
                const SizedBox(height: QurafySpacing.space3),
                Row(
                  children: [
                    Container(
                      width: 32.0,
                      height: 32.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.edge, width: 1.0),
                      ),
                      child: Text(
                        item.initials,
                        style: typo.caption.copyWith(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.authorLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typo.label.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 1.0),
                          Text(
                            item.roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typo.caption.copyWith(
                              fontSize: 11.0,
                              color: colors.muted,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu misi "Support Qurafy" di atas satu-satunya `QfPlanSurface` pada layar
/// ini (`docs/design-system.md` §9.5) untuk menyampaikan makna kontribusi Pro.
class _SupportMissionCard extends StatelessWidget {
  const _SupportMissionCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return QfPlanSurface(
      padding: QurafySpacing.all4,
      radius: 16.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.heartHandshake, size: 18.0, color: colors.muted),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  context.l10n.subSupportMissionTitle,
                  style: typo.fontVoice.copyWith(
                    fontSize: 16.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            context.l10n.subSupportMissionBody,
            style: typo.body.copyWith(
              fontSize: 13.0,
              color: colors.muted,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bagian pemilih paket Pro dalam susunan berdampingan kiri-kanan (2 kolom)
/// yang bersih, modern, dan otomatis menumpuk vertikal pada layar sempit
/// atau perbesaran teks tinggi. Dilengkapi catatan pembatalan dan tautan legal
/// nyata (`Syarat & Ketentuan`, `Kebijakan Privasi`) serta menangani state
/// memuat, kosong, dan gagal (R-24, R-26, R-27).
class _CleanPlanPickerSection extends StatelessWidget {
  final SubscriptionPlansState state;
  final String? selectedPlanId;
  final ValueChanged<String> onSelectPlan;
  final BillingProduct? Function(String? productId) productFor;
  final bool trialAvailable;

  const _CleanPlanPickerSection({
    required this.state,
    required this.selectedPlanId,
    required this.onSelectPlan,
    required this.productFor,
    required this.trialAvailable,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.subPromoPickerTitle,
          style: typo.heading.copyWith(
            fontSize: 16.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          l10n.subPromoPickerSubtitle,
          style: typo.caption.copyWith(
            fontSize: 12.5,
            color: colors.muted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: QurafySpacing.space4),
        switch (state) {
          SubscriptionPlansLoaded(:final plans) => _buildPlanOptions(
            context,
            plans,
          ),
          SubscriptionPlansError(:final message) => _CatalogStatusBox(
            icon: LucideIcons.circleAlert,
            title: l10n.subPromoPlansLoadFailed,
            subtitle: message,
            actionLabel: l10n.subReload,
            onAction: () => context.read<SubscriptionPlansCubit>().load(
              context.read<LocaleCubit>().state.code,
            ),
          ),
          _ => _LoadingStatusBox(message: l10n.subPromoLoadingPlans),
        },
        const SizedBox(height: QurafySpacing.space3),
        const _PlanLegalFooter(),
      ],
    );
  }

  Widget _buildPlanOptions(
    BuildContext context,
    List<SubscriptionPlan> allPlans,
  ) {
    final paid = allPlans.where((plan) => !plan.isFree).toList()
      ..sort((a, b) {
        if (a.highlighted == b.highlighted) {
          return a.sortOrder.compareTo(b.sortOrder);
        }
        return a.highlighted ? -1 : 1;
      });

    if (paid.isEmpty) {
      final l10n = context.l10n;
      return _CatalogStatusBox(
        icon: LucideIcons.packageOpen,
        title: l10n.subPromoNoPaidTitle,
        subtitle: l10n.subPromoNoPaidSubtitle,
        actionLabel: l10n.subReload,
        onAction: () => context.read<SubscriptionPlansCubit>().load(
          context.read<LocaleCubit>().state.code,
        ),
      );
    }

    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = QurafySpacing.space3;
        final useSideBySide =
            paid.length >= 2 &&
            constraints.maxWidth >= 290.0 &&
            textScale <= 1.35;

        if (!useSideBySide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < paid.length; i++) ...[
                _ModernPlanOptionCard(
                  plan: paid[i],
                  selected: paid[i].id == selectedPlanId,
                  onTap: () => onSelectPlan(paid[i].id),
                  storeProduct: productFor(paid[i].playStoreProductId),
                  trialAvailable: trialAvailable,
                ),
                if (i < paid.length - 1) const SizedBox(height: gap),
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < paid.length; i += 2) {
          final hasSecond = i + 1 < paid.length;
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ModernPlanOptionCard(
                      plan: paid[i],
                      selected: paid[i].id == selectedPlanId,
                      onTap: () => onSelectPlan(paid[i].id),
                      storeProduct: productFor(paid[i].playStoreProductId),
                      trialAvailable: trialAvailable,
                    ),
                  ),
                  if (hasSecond) ...[
                    const SizedBox(width: gap),
                    Expanded(
                      child: _ModernPlanOptionCard(
                        plan: paid[i + 1],
                        selected: paid[i + 1].id == selectedPlanId,
                        onTap: () => onSelectPlan(paid[i + 1].id),
                        storeProduct: productFor(
                          paid[i + 1].playStoreProductId,
                        ),
                        trialAvailable: trialAvailable,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
          if (i + 2 < paid.length) {
            rows.add(const SizedBox(height: gap));
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

/// Kartu pilihan paket bergaya editorial gelap senada `SubscriptionPlansPage`:
/// garis tepi putih bersih dan lingkaran centang putih hanya menyala saat kartu
/// tersebut sedang dipilih (`selected == true`), sedangkan kartu lainnya kembali
/// tenang (`surface` + `edgeSoft`).
class _ModernPlanOptionCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool selected;
  final VoidCallback onTap;
  final BillingProduct? storeProduct;
  final bool trialAvailable;

  const _ModernPlanOptionCard({
    required this.plan,
    required this.selected,
    required this.onTap,
    this.storeProduct,
    this.trialAvailable = false,
  });

  String _shortTitle(BuildContext context, SubscriptionPlan plan) {
    final l10n = context.l10n;
    if (plan.isYearly) return l10n.subCycleYearly;
    if (plan.billingPeriod == BillingPeriod.monthly) {
      return l10n.subCycleMonthly;
    }
    return plan.displayName;
  }

  String _cadenceCaption(BuildContext context, SubscriptionPlan plan) {
    final l10n = context.l10n;
    if (plan.isYearly) return l10n.subBilling12Months;
    return l10n.subBillingMonthlyEach;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    final isBestValue = plan.highlighted || plan.isYearly;
    final shortTitle = _shortTitle(context, plan);
    // Harga resmi dari toko bila sudah dimuat; placeholder hanya pengaman.
    final price = storeProduct?.price ?? planPricePlaceholder(plan) ?? '-';
    final hasFreeTrial =
        trialAvailable && (storeProduct?.hasFreeTrial ?? false);
    // Tanpa harga pembanding saat trial agar tidak menyesatkan.
    final strikePrice = trialAvailable
        ? null
        : planStrikePricePlaceholder(plan);
    final period = localizedPlanPeriodLabel(context, plan);
    final cadence = _cadenceCaption(context, plan);

    final borderColor = selected
        ? Colors.white.withValues(alpha: 0.72)
        : colors.edgeSoft;
    final bgColor = selected
        ? Color.alphaBlend(Colors.white.withValues(alpha: 0.04), colors.surface)
        : colors.surface;

    return Semantics(
      selected: selected,
      button: true,
      label: isBestValue
          ? l10n.subPlanSemanticsBestValue(plan.displayName, price, period)
          : l10n.subPlanSemantics(plan.displayName, price, period),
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
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                shortTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typo.label.copyWith(
                                  fontSize: 14.0,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: selected ? colors.ink : colors.body,
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ),
                            const SizedBox(width: QurafySpacing.space2),
                            _PlanSelectionBadge(selected: selected),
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
                            const SizedBox(height: 6.0),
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
                                  cadence,
                                  style: typo.caption.copyWith(
                                    fontSize: 11.5,
                                    color: colors.muted,
                                    height: 1.3,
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
              child: _SavingsEdgePill(highlightedWithAccent: selected),
            ),
        ],
      ),
    );
  }
}

/// Lencana "Lebih hemat" di garis tepi atas kartu tahunan.
class _SavingsEdgePill extends StatelessWidget {
  final bool highlightedWithAccent;

  const _SavingsEdgePill({required this.highlightedWithAccent});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final bgColor = highlightedWithAccent
        ? Color.alphaBlend(colors.accentSoft, colors.surface)
        : colors.edgeSoft;
    final borderColor = highlightedWithAccent
        ? colors.accent.withValues(alpha: 0.45)
        : colors.edge;
    final textColor = highlightedWithAccent ? colors.accent : colors.muted;

    return AnimatedContainer(
      duration: QurafyTheme.motionFast,
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Text(
        context.l10n.subBestValuePill,
        style: typo.caption.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: textColor,
          letterSpacing: 0.1,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Indikator bulat putih bersih untuk menandai kartu paket yang sedang aktif,
/// selaras dengan tema `SubscriptionPlansPage`.
class _PlanSelectionBadge extends StatelessWidget {
  final bool selected;

  const _PlanSelectionBadge({required this.selected});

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

/// Keterangan harga contoh dan tautan dokumen legal (`Syarat & Ketentuan` serta
/// `Kebijakan Privasi`) dengan area sentuh minimum >= 44dp (R-03, R-24, R-26).
class _PlanLegalFooter extends StatelessWidget {
  const _PlanLegalFooter();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    return Column(
      children: [
        Text(
          l10n.subShowingNoticeLine(l10n.subPriceNotice),
          textAlign: TextAlign.center,
          style: typo.caption.copyWith(
            fontSize: 11.5,
            color: colors.muted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 2.0),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4.0,
          children: [
            _LegalLinkButton(
              label: l10n.subTermsLink,
              onTap: () => context.push(LegalPage.termsPath),
            ),
            Text(
              '·',
              style: typo.caption.copyWith(fontSize: 12.0, color: colors.faint),
            ),
            _LegalLinkButton(
              label: l10n.subPrivacyLink,
              onTap: () => context.push(LegalPage.privacyPath),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tombol teks ringkas untuk tautan dokumen legal dengan target sentuh >= 44dp.
class _LegalLinkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LegalLinkButton({required this.label, required this.onTap});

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

/// Indikator pemuatan berteks untuk memenuhi standar aksesibilitas state pemuatan.
class _LoadingStatusBox extends StatelessWidget {
  final String message;

  const _LoadingStatusBox({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 18.0,
            height: 18.0,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              color: colors.muted,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Text(
              message,
              style: typo.body.copyWith(fontSize: 13.5, color: colors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak status saat daftar paket kosong atau gagal dimuat, lengkap dengan aksi muat ulang.
class _CatalogStatusBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const _CatalogStatusBox({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18.0, color: colors.muted),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  title,
                  style: typo.label.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            subtitle,
            style: typo.caption.copyWith(
              fontSize: 12.5,
              color: colors.muted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          QfButton(
            label: actionLabel,
            onPressed: onAction,
            variant: QfButtonVariant.secondary,
            size: QfButtonSize.md,
          ),
        ],
      ),
    );
  }
}

/// Bilah aksi bawah dengan satu-satunya tombol utama beraksen hijau (label
/// pembelian atau trial dari l10n),
/// tombol lewati berarea sentuh >= 48dp, dan catatan jaminan akses gratis (MR-21).
class _BottomActionDock extends StatelessWidget {
  final String label;
  final String? summary;
  final bool isBusy;
  final VoidCallback onPrimaryTap;
  final VoidCallback onSkipTap;

  const _BottomActionDock({
    required this.label,
    required this.isBusy,
    required this.onPrimaryTap,
    required this.onSkipTap,
    this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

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
                    summary!,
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
                  label: label,
                  onPressed: isBusy ? null : onPrimaryTap,
                  variant: QfButtonVariant.light,
                  size: QfButtonSize.lg,
                  expand: true,
                ),
                const SizedBox(height: QurafySpacing.space1),
                TextButton(
                  onPressed: onSkipTap,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.muted,
                    minimumSize: const Size.fromHeight(48.0),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: Text(
                    l10n.subGoToHomeCta,
                    style: typo.label.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: colors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  l10n.subMushafStaysFree,
                  textAlign: TextAlign.center,
                  style: typo.caption.copyWith(
                    fontSize: 11.5,
                    color: colors.muted,
                    height: 1.4,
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

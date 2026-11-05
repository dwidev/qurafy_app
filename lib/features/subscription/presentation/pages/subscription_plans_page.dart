import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../domain/entities/entitlement.dart';
import '../../domain/entities/subscription_plan.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/entitlement_state.dart';
import '../cubit/subscription_plans_cubit.dart';
import '../cubit/subscription_plans_state.dart';
import '../widgets/free_plan_card.dart';
import '../widgets/plan_feature_icons.dart';
import '../widgets/subscription_plan_card.dart';

class SubscriptionPlansPage extends StatefulWidget {
  const SubscriptionPlansPage({super.key});

  @override
  State<SubscriptionPlansPage> createState() => _SubscriptionPlansPageState();
}

class _SubscriptionPlansPageState extends State<SubscriptionPlansPage> {
  late final SubscriptionPlansCubit _plansCubit;

  @override
  void initState() {
    super.initState();
    _plansCubit = getIt<SubscriptionPlansCubit>();
    _plansCubit.load();
  }

  @override
  void dispose() {
    _plansCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<EntitlementCubit, EntitlementState>(
          builder: (context, state) {
            if (state.isPro) {
              return BlocBuilder<
                SubscriptionPlansCubit,
                SubscriptionPlansState
              >(
                bloc: _plansCubit,
                builder: (context, plansState) {
                  final proPlan = plansState is SubscriptionPlansLoaded
                      ? plansState.plans
                            .where((plan) => !plan.isFree)
                            .firstOrNull
                      : null;
                  return _ProStatusView(
                    entitlement: state.entitlementOrNull ?? Entitlement.free,
                    featureItems: proPlan?.featureItems ?? const [],
                    featureKeys: proPlan?.features ?? const [],
                  );
                },
              );
            }

            return _CatalogBody(plansCubit: _plansCubit);
          },
        ),
      ),
    );
  }
}

/// Pembungkus katalog: memuat daftar paket dari server lalu menyerahkannya ke
/// katalog. Loading, kosong, dan gagal ditangani terpisah supaya pengguna tahu
/// bedanya "belum ada paket" dan "gagal memuat".
class _CatalogBody extends StatelessWidget {
  final SubscriptionPlansCubit plansCubit;

  const _CatalogBody({required this.plansCubit});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubscriptionPlansCubit, SubscriptionPlansState>(
      bloc: plansCubit,
      builder: (context, state) {
        return switch (state) {
          SubscriptionPlansLoaded(:final plans) when plans.isNotEmpty =>
            _CatalogView(plans: plans),
          SubscriptionPlansLoaded() => _CatalogMessageView(
            title: 'Katalog belum tersedia',
            message: 'Belum ada paket yang bisa ditampilkan saat ini.',
            onRetry: plansCubit.load,
          ),
          SubscriptionPlansError(:final message) => _CatalogMessageView(
            title: 'Gagal memuat paket',
            message: message,
            onRetry: plansCubit.load,
          ),
          _ => const Center(
            child: Padding(
              padding: EdgeInsets.all(QurafySpacing.space6),
              child: CircularProgressIndicator(strokeWidth: 2.0),
            ),
          ),
        };
      },
    );
  }
}

/// Layar status katalog (kosong / gagal) dengan tombol coba lagi.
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

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.packageX, size: 32.0, color: colors.muted),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              title,
              textAlign: TextAlign.center,
              style: typo.heading.copyWith(
                fontSize: 17.0,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              message,
              textAlign: TextAlign.center,
              style: typo.body.copyWith(
                fontSize: 13.5,
                color: colors.muted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(
              onPressed: onRetry,
              variant: QfButtonVariant.secondary,
              size: QfButtonSize.md,
              label: 'Coba lagi',
            ),
          ],
        ),
      ),
    );
  }
}

/// Katalog langganan untuk pengguna Free.
///
/// Tampilan carousel horizontal: pengguna membandingkan kartu Pro (Tahunan/Bulanan)
/// dan kartu Gratis berdampingan.
///
/// Desain modern & clean:
/// - Kartu tidak memiliki scroll internal (seluruh konten tampil utuh).
/// - Seluruh halaman yang menggulir vertikal dengan `SingleChildScrollView`.
/// - Tombol hitam elegan `QfButtonVariant.dark` di dasar setiap kartu Pro.
/// - Status bar netral di dasar kartu Gratis.
class _CatalogView extends StatefulWidget {
  /// Paket dari server, sudah terurut menurut `sortOrder`.
  final List<SubscriptionPlan> plans;

  const _CatalogView({required this.plans});

  @override
  State<_CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<_CatalogView> {
  late final PageController _pageController;
  late int _currentPage;

  /// Tinggi carousel, diukur dari kartu tertinggi (fitur terbanyak). `null`
  /// sebelum pengukuran selesai — carousel dirender `SizedBox.shrink()` dulu
  /// supaya tak ada frame awal yang overflow.
  double? _carouselHeight;

  /// Probe untuk mengukur tinggi alami kartu tertinggi.
  final GlobalKey _probeKey = GlobalKey();

  /// Urutan kartu di carousel: Gratis paling kiri, lalu paket berbayar dengan
  /// unggulan (tahunan) lebih dulu, disusul bulanan.
  List<SubscriptionPlan> get _orderedPlans {
    final free = widget.plans.where((plan) => plan.isFree).toList();
    final paid = widget.plans.where((plan) => !plan.isFree).toList()
      ..sort((a, b) {
        if (a.highlighted == b.highlighted) {
          return a.sortOrder.compareTo(b.sortOrder);
        }
        return a.highlighted ? -1 : 1;
      });
    return [...free, ...paid];
  }

  /// Menentukan kartu yang aktif pertama kali.
  ///
  /// Pilihannya adalah paket unggulan (tahunan), bukan Gratis, supaya pengguna
  /// langsung melihat penawaran terbaik. Bila server tidak menandai paket mana
  /// pun sebagai unggulan, paket tahunan dipakai; bila itu pun tidak ada,
  /// daftar dimulai dari kartu pertama.
  @override
  void initState() {
    super.initState();
    final plans = _orderedPlans;
    var initial = plans.indexWhere((plan) => plan.highlighted);
    if (initial < 0) {
      initial = plans.indexWhere((plan) => plan.isYearly);
    }
    if (initial < 0) initial = 0;
    _currentPage = initial;
    _pageController = PageController(
      viewportFraction: 0.85,
      initialPage: initial,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeight());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Membaca tinggi alami kartu tertinggi dan memperbarui tinggi carousel.
  void _measureHeight() {
    final ctx = _probeKey.currentContext;
    if (ctx == null || !mounted) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final height = box.size.height;
    if ((_carouselHeight ?? 0) != height) {
      setState(() => _carouselHeight = height);
    }
  }

  /// Membangun lembar katalog langganan.
  ///
  /// Susunannya dari atas ke bawah: bilah tutup, header editorial yang ringkas,
  /// probe tersembunyi, carousel kartu, lalu indikator titik. Dua bagian punya
  /// alasan yang tidak terbaca dari kodenya:
  ///
  /// Probe diukur di luar aliran visual (`Align`, bukan `Expanded`) karena
  /// tujuannya mengukur tinggi alami kartu tertinggi. Lebarnya harus sama
  /// persis dengan satu halaman `PageView` (0.85 × lebar layar) agar angka yang
  /// terukur benar-benar tinggi kartu, bukan tinggi hasil peregangan kolom.
  ///
  /// Carousel memakai `PageView` karena kartu aktif harus nge-snap ke tengah
  /// dengan kartu kiri dan kanan mengintip; tiap kartu setinggi kontennya
  /// sendiri lalu diposisikan di tengah vertikal.
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final plans = _orderedPlans;
    final safeIndex = _currentPage.clamp(0, plans.length - 1);
    final pageWidth = MediaQuery.sizeOf(context).width * 0.85;

    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeight());

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: QurafySpacing.space6 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CloseBar(onClose: () => context.pop()),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space5,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const QfQurafyProWordmark(fontSize: 17.0, badgeSize: 9.0),
                const SizedBox(height: 12.0),
                Text(
                  'Jangan biarkan sibuk\nmemutus khatammu',
                  style: typo.heading.copyWith(
                    fontSize: 27.0,
                    fontWeight: FontWeight.w800,
                    color: colors.ink,
                    height: 1.15,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 8.0),
                Text(
                  'Bersama Al-Qur\'an, sedikit demi sedikit hingga khatam.',
                  style: typo.body.copyWith(
                    fontSize: 13.5,
                    color: colors.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),

          Align(
            alignment: Alignment.topLeft,
            child: _MeasureProbe(
              probeKey: _probeKey,
              plans: plans,
              width: pageWidth,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          _PlanCarousel(
            plans: plans,
            controller: _pageController,
            currentIndex: _currentPage,
            height: _carouselHeight,
            onPageChanged: (index) => setState(() => _currentPage = index),
          ),
          const SizedBox(height: QurafySpacing.space3),
          _PlanDots(count: plans.length, currentIndex: safeIndex),
          const SizedBox(height: QurafySpacing.space5),
          const _TrustNote(),
        ],
      ),
    );
  }
}

/// Probe pengukur tinggi: merender seluruh kartu dalam satu `Row` (lebar sama
/// dengan halaman PageView) lalu membaca tinggi kartu tertinggi — tanpa cat
/// (opacity 0) dan tanpa memakan ruang vertikal.
class _MeasureProbe extends StatelessWidget {
  final GlobalKey probeKey;
  final List<SubscriptionPlan> plans;
  final double width;

  const _MeasureProbe({
    required this.probeKey,
    required this.plans,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 0.0,
      width: width,
      child: OverflowBox(
        maxHeight: double.infinity,
        alignment: Alignment.topLeft,
        child: Offstage(
          offstage: true,
          child: IntrinsicHeight(
            key: probeKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final plan in plans)
                  SizedBox(
                    width: width,
                    child: plan.isFree
                        ? FreePlanCard(plan: plan)
                        : SubscriptionPlanCard(plan: plan),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Carousel kartu langganan (PageView).
///
/// Kartu aktif nge-snap ke tengah dengan kartu di sisi kiri/kanan mengintip
/// (`viewportFraction: 0.85`). Tiap kartu setinggi kontennya (`mainAxisSize:
/// min`) dan diposisikan di tengah vertikal — kartu pendek tidak melar ke
/// bawah. Tinggi PageView mengikuti kartu tertinggi ([height]).
class _PlanCarousel extends StatelessWidget {
  final List<SubscriptionPlan> plans;
  final PageController controller;
  final int currentIndex;

  /// Tinggi PageView; `null` sebelum terukur → render kosong dulu.
  final double? height;
  final ValueChanged<int> onPageChanged;

  const _PlanCarousel({
    required this.plans,
    required this.controller,
    required this.currentIndex,
    required this.height,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedHeight = height;
    if (plans.isEmpty || resolvedHeight == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: resolvedHeight + 20,
      child: PageView.builder(
        controller: controller,
        onPageChanged: onPageChanged,
        padEnds: true,
        itemCount: plans.length,
        itemBuilder: (context, index) {
          final isActive = index == currentIndex;

          return AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              double scale = 1.0;
              if (controller.position.haveDimensions) {
                final page = controller.page ?? currentIndex.toDouble();
                final diff = (page - index).abs().clamp(0.0, 1.0);
                scale = 1.0 - (diff * 0.05);
              } else {
                scale = isActive ? 1.0 : 0.95;
              }

              return Container(
                padding: EdgeInsets.only(bottom: 20),
                child: Center(
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.center,
                    child: Opacity(
                      opacity: isActive ? 1.0 : 0.55,
                      child: child,
                    ),
                  ),
                ),
              );
            },
            child: plans[index].isFree
                ? FreePlanCard(plan: plans[index])
                : SubscriptionPlanCard(plan: plans[index]),
          );
        },
      ),
    );
  }
}

/// Indikator posisi slide carousel: pil aktif memanjang, lingkaran pasif.
class _PlanDots extends StatelessWidget {
  final int count;
  final int currentIndex;

  const _PlanDots({required this.count, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (count <= 1) return const SizedBox.shrink();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3.0),
            width: i == currentIndex ? 20.0 : 5.0,
            height: 5.0,
            decoration: BoxDecoration(
              color: i == currentIndex ? colors.ink : colors.edge,
              borderRadius: BorderRadius.circular(999.0),
            ),
          ),
      ],
    );
  }
}

/// Bar tutup di pojok kanan atas. Halaman ini dibuka dari mana saja, jadi
/// tombol tutup harus selalu ada tanpa memakan ruang AppBar.
class _CloseBar extends StatelessWidget {
  final VoidCallback onClose;

  const _CloseBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space2,
        QurafySpacing.space3,
        0,
      ),
      child: Row(
        children: [
          Text(
            'Langganan',
            style: context.typography.label.copyWith(
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              color: colors.muted,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onClose,
            icon: Icon(LucideIcons.x, size: 20.0, color: colors.muted),
            tooltip: 'Tutup',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

/// Catatan kepercayaan di bawah katalog. Tanpa tautan "pulihkan": pemulihan
/// pembelian akan ditangani otomatis oleh lapisan IAP saat terpasang, jadi
/// tidak perlu tombol yang belum berfungsi.
class _TrustNote extends StatelessWidget {
  const _TrustNote();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space5),
      child: Column(
        children: [
          Icon(LucideIcons.shieldCheck, size: 15.0, color: colors.faint),
          const SizedBox(height: 6.0),
          Text(
            'Pembayaran diproses oleh Google Play atau App Store. '
            'Bisa berhenti kapan saja.',
            textAlign: TextAlign.center,
            style: typo.caption.copyWith(
              fontSize: 11.0,
              color: colors.faint,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProStatusView extends StatelessWidget {
  final Entitlement entitlement;

  /// Teks benefit dari katalog server (`featureItems`). Kosong berarti katalog
  /// belum termuat; daftar benefit lalu tidak ditampilkan.
  final List<PlanFeatureItem> featureItems;

  /// Feature key paket Pro, dipakai lebih dulu saat menentukan ikon.
  final List<String> featureKeys;

  const _ProStatusView({
    required this.entitlement,
    this.featureItems = const [],
    this.featureKeys = const [],
  });

  /// Membangun tampilan status Pro yang sedang aktif.
  ///
  /// Header-nya sengaja memakai wordmark dan susunan yang sama dengan paywall
  /// (`docs/roadmap.md` §11, R-31) supaya identitas di layar paywall dan layar
  /// status terbaca sebagai satu tempat, bukan dua halaman berbeda.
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
          Row(
            children: [
              const QfQurafyProWordmark(fontSize: 16.0, badgeSize: 9.5),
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
                  'Aktif',
                  style: typo.caption.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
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
          QfSurfaceCard(
            padding: const EdgeInsets.all(QurafySpacing.space4),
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
                if (featureItems.isNotEmpty)
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: colors.edgeSoft, width: 1.0),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < featureItems.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1.0, color: colors.edgeSoft),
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

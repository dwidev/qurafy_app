import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/subscription_plan.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/subscription_plans_cubit.dart';
import '../cubit/subscription_plans_state.dart';
import '../widgets/plan_feature_icons.dart';
import '../widgets/plan_price_placeholder.dart';

/// Data satu kartu ulasan aplikasi Qurafy.
///
/// Nilai default memakai penanda jujur (`isPlaceholder = true`) sampai ulasan
/// terverifikasi dari pengguna atau toko aplikasi disambungkan (R-18, R-38).
class ProAppReviewItem {
  final String quote;
  final String authorLabel;
  final String initials;
  final int rating;
  final bool isPlaceholder;

  const ProAppReviewItem({
    required this.quote,
    required this.authorLabel,
    required this.initials,
    this.rating = 5,
    this.isPlaceholder = false,
  }) : assert(rating >= 1 && rating <= 5);
}

/// Daftar penanda jujur untuk ruang ulasan pembaca sampai sumber ulasan
/// terverifikasi disambungkan. Tidak memakai nama fiktif atau klaim palsu.
const List<ProAppReviewItem> kPlaceholderAppReviews = [
  ProAppReviewItem(
    quote: 'Alhamdulillah Qurafy membantu saya dalam menyelesaikan Khatam Al Quran dan membangun kebiasan baik',
    authorLabel: 'Fahmi Dwi',
    initials: 'FD',
    rating: 5,
    isPlaceholder: true,
  ),
  ProAppReviewItem(
    quote: '[Ulasan asli koordinator grup tentang pembagian porsi bacaan di Khatam Bareng.]',
    authorLabel: '[Nama koordinator]',
    initials: 'KB',
    rating: 5,
    isPlaceholder: true,
  ),
  ProAppReviewItem(
    quote: '[Ulasan asli pengguna tentang rekap progres dan jeda rencana tanpa menghapus riwayat.]',
    authorLabel: '[Nama pengguna]',
    initials: 'CP',
    rating: 5,
    isPlaceholder: true,
  ),
];

/// Layar pengantar Qurafy PRO yang tampil setelah login dan izin lokasi.
///
/// Design Read: post-onboarding editorial upgrade screen for Muslim Quran
/// readers, in calm editorial dark-emerald language, dial ENERGY 2 / RHYTHM 3 /
/// MOTION 1.
///
/// Alasan keputusan desain (R-31, `docs/design-system.md` §2, §3, §9.5, §11):
/// - Tema `QurafyTheme.dark`: kanvas hitam `paper` menyatu alami dengan bagian
///   bawah foto `group-arab-mobile.jpg` yang sudah gelap dan menghadirkan aksen
///   neon hijau (`accent` `#4ADE80`) sesuai token resmi dark mode.
/// - Grid kemampuan Pro responsif 2 kolom (jatuh ke 1 kolom pada layar sempit
///   atau perbesaran teks) dengan ikon `muted` tanpa kotak hijau berulang:
///   memudahkan pemindaian cepat tanpa menyebarkan aksen ke setiap kartu (R-03,
///   R-14).
/// - Ulasan pembaca dalam gulir horizontal dilengkapi indikator rating bintang
///   (`Icons.star_rounded`, `muted` vs `edge`) untuk menunjukkan penilaian
///   ulasan aplikasi sebagaimana diminta pengguna, tetap berlabel jujur sampai
///   data terverifikasi masuk (R-04, R-18, R-38).
/// - Blok misi "Support Qurafy" di atas `QfPlanSurface` tunggal per layar:
///   menempatkan pesan kontribusi bagi kaum muslimin pada bidang permukaan
///   utama yang terpisah dari kontrol pilihan paket (§9.5).
/// - Kartu pilihan paket Pro ringkas dengan indikator radio yang dapat dipilih
///   langsung sebelum menekan tombol utama `Mulai Gratis`.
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
    _plansCubit.load();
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

  /// Menjalankan aksi utama tombol "Mulai Gratis" sesuai pola `SubscriptionPlanCard`:
  /// menyegarkan status langganan bila `EntitlementCubit` tersedia di pohon
  /// widget dan membuka katalog langganan penuh bila paket belum siap dibeli.
  void _onStartTrialTap(BuildContext innerContext, SubscriptionPlan? plan) {
    final entitlementCubit = innerContext.read<EntitlementCubit?>();
    if (entitlementCubit != null) {
      entitlementCubit.refreshNow();
      final planLabel = plan?.displayName ?? 'Qurafy Pro';
      QfSnackBar.success(
        innerContext,
        'Uji coba $planLabel akan segera tersedia. Status langganan diperbarui.',
      );
      return;
    }
    context.push(AppRouter.subscriptionPlansPath);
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
    return Theme(
      data: QurafyTheme.dark,
      child: Builder(
        builder: (darkContext) {
          final colors = darkContext.colors;
          return BlocProvider<SubscriptionPlansCubit>.value(
            value: _plansCubit,
            child: BlocBuilder<SubscriptionPlansCubit, SubscriptionPlansState>(
              builder: (blocContext, plansState) {
                final activePlan = _resolveActivePlan(plansState);

                return Scaffold(
                  backgroundColor: colors.paper,
                  body: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _EditorialPhotoHeader(onClose: _finish),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: QurafySpacing.space5,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 480.0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _FeaturesGridSection(state: plansState),
                                        const SizedBox(
                                          height: QurafySpacing.space8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // _HorizontalReviewsSection(
                              //   reviews: widget.reviews,
                              // ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: QurafySpacing.space5,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 480.0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const _SupportMissionCard(),
                                        const SizedBox(
                                          height: QurafySpacing.space8,
                                        ),
                                        _SimplePlanPickerSection(
                                          state: plansState,
                                          selectedPlanId: activePlan?.id,
                                          onSelectPlan: _selectPlan,
                                        ),
                                        const SizedBox(
                                          height: QurafySpacing.space6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _BottomActionDock(
                        onPrimaryTap: () =>
                            _onStartTrialTap(blocContext, activePlan),
                        onSkipTap: _finish,
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Puncak halaman bergambar `assets/images/group-arab-mobile.jpg` yang menyatu
/// ke warna `paper` di bagian bawah, diiringi wordmark dan judul rata kiri.
class _EditorialPhotoHeader extends StatelessWidget {
  final VoidCallback onClose;

  const _EditorialPhotoHeader({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final topInset = MediaQuery.paddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final imageHeight = (screenHeight * 0.42).clamp(260.0, 360.0);

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: imageHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/group-arab-mobile.jpg',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.0, -0.35),
                    semanticLabel: 'Sekelompok pembaca berdiskusi melihat jadwal bacaan di ponsel',
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colors.heroGradientStart.withValues(alpha: 0.45),
                          Colors.transparent,
                          colors.paper.withValues(alpha: 0.88),
                          colors.paper,
                        ],
                        stops: const [0.0, 0.34, 0.82, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space5,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QfQurafyProWordmark(
                        fontSize: 16.0,
                        textColor: colors.ink,
                        badgeSize: 10.0,
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      Text(
                        'Jaga ritme khatam sendiri maupun bersama grup',
                        style: typo.heading.copyWith(
                          fontSize: 24.0,
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
                          height: 1.25,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      Text(
                        'Qurafy Pro membuka jeda rencana tanpa batas kuota, ruang kelola Khatam Bareng, dan catatan perjalanan lintas bulan.',
                        style: typo.body.copyWith(
                          fontSize: 14.0,
                          color: colors.muted,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space6),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        Positioned(
          top: topInset + QurafySpacing.space2,
          right: QurafySpacing.space4,
          child: _CloseIconButton(onPressed: onClose),
        ),
      ],
    );
  }
}

/// Tombol tutup bundar dengan ukuran sentuh penuh 48x48dp dan tepi kontras >= 3:1.
class _CloseIconButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CloseIconButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: 'Tutup halaman pengantar Pro',
      child: Tooltip(
        message: 'Nanti saja',
        child: Material(
          color: colors.surface.withValues(alpha: 0.88),
          shape: CircleBorder(
            side: BorderSide(color: colors.faint, width: 1.0),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 48.0,
              height: 48.0,
              child: Icon(LucideIcons.x, size: 18.0, color: colors.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bagian daftar kemampuan Pro dalam susunan grid responsif yang bersumber dari
/// katalog server, lengkap dengan penanganan state memuat, kosong, dan gagal.
class _FeaturesGridSection extends StatelessWidget {
  final SubscriptionPlansState state;

  const _FeaturesGridSection({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Yang terbuka di paket Pro',
          style: typo.heading.copyWith(
            fontSize: 16.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        switch (state) {
          SubscriptionPlansLoaded(:final plans) => _buildLoadedGrid(
            context,
            plans,
          ),
          SubscriptionPlansError(:final message) => _CatalogStatusBox(
            icon: LucideIcons.circleAlert,
            title: 'Gagal memuat rincian fitur dari server',
            subtitle: message,
            actionLabel: 'Muat ulang',
            onAction: context.read<SubscriptionPlansCubit>().load,
          ),
          _ => const _LoadingStatusBox(message: 'Memuat rincian fitur Pro...'),
        },
      ],
    );
  }

  Widget _buildLoadedGrid(BuildContext context, List<SubscriptionPlan> plans) {
    final paidPlans = plans.where((plan) => !plan.isFree).toList();
    final targetPlan =
        paidPlans.where((plan) => plan.highlighted).firstOrNull ??
        paidPlans.firstOrNull;

    if (targetPlan == null || targetPlan.featureItems.isEmpty) {
      return _CatalogStatusBox(
        icon: LucideIcons.packageOpen,
        title: 'Rincian paket belum tersedia',
        subtitle: 'Daftar fitur Pro sedang diperbarui di server. Kamu tetap bisa memilih paket di bawah atau masuk ke beranda.',
        actionLabel: 'Coba muat lagi',
        onAction: context.read<SubscriptionPlansCubit>().load,
      );
    }

    final items = targetPlan.featureItems;
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = QurafySpacing.space3;
        final useTwoColumns = constraints.maxWidth >= 320.0 && textScale <= 1.3;

        if (!useTwoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _FeatureGridTile(
                  item: items[i],
                  featureKeys: targetPlan.features,
                ),
                if (i < items.length - 1) const SizedBox(height: gap),
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < items.length; i += 2) {
          final hasSecond = i + 1 < items.length;
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _FeatureGridTile(
                      item: items[i],
                      featureKeys: targetPlan.features,
                    ),
                  ),
                  if (hasSecond) ...[
                    const SizedBox(width: gap),
                    Expanded(
                      child: _FeatureGridTile(
                        item: items[i + 1],
                        featureKeys: targetPlan.features,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
          if (i + 2 < items.length) {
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

/// Satu sel pada grid fitur Pro: permukaan `surface` tenang dengan border
/// tipis `edge` dan ikon `muted` tanpa kotak latar hijau.
class _FeatureGridTile extends StatelessWidget {
  final PlanFeatureItem item;
  final List<String> featureKeys;

  const _FeatureGridTile({required this.item, required this.featureKeys});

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
          Icon(
            PlanFeatureIcons.forItem(item, featureKeys: featureKeys),
            size: 18.0,
            color: colors.muted,
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            item.title,
            style: typo.label.copyWith(
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              color: colors.ink,
              height: 1.35,
            ),
          ),
          if (item.subtitle != null) ...[
            const SizedBox(height: 4.0),
            Text(
              item.subtitle!,
              style: typo.caption.copyWith(
                fontSize: 12.0,
                color: colors.muted,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bagian daftar ulasan pembaca dengan rating bintang dalam gulir horizontal.
///
/// Lebar kartu menyesuaikan layar sempit agar tidak meluber, dan tinggi baris
/// tidak dikunci kaku sehingga aman pada perbesaran teks 200%.
// ignore: unused_element
class _HorizontalReviewsSection extends StatelessWidget {
  final List<ProAppReviewItem> reviews;

  const _HorizontalReviewsSection({required this.reviews});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    if (reviews.isEmpty) {
      return const SizedBox.shrink();
    }

    final hasPlaceholder = reviews.any((item) => item.isPlaceholder);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth = (screenWidth * 0.78).clamp(240.0, 300.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space5),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: QurafySpacing.space2,
                    runSpacing: QurafySpacing.space1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Cerita pembaca Qurafy',
                        style: typo.heading.copyWith(
                          fontSize: 16.0,
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                        ),
                      ),
                    ],
                  ),
                  if (hasPlaceholder) ...[
                    const SizedBox(height: QurafySpacing.space1),
                    Text(
                      'Menampilkan penanda tempat sampai ulasan terverifikasi dari pengguna tersedia.',
                      style: typo.caption.copyWith(
                        fontSize: 12.0,
                        color: colors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space5),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < reviews.length; i++) ...[
                  SizedBox(
                    width: cardWidth,
                    child: _ReviewHorizontalCard(item: reviews[i]),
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

/// Kartu ulasan individual di dalam deret horizontal, menampilkan rating
/// bintang, isi ulasan, dan identitas berinisial.
class _ReviewHorizontalCard extends StatelessWidget {
  final ProAppReviewItem item;

  const _ReviewHorizontalCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: 'Penilaian ${item.rating} dari 5 bintang',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    final filled = index < item.rating;
                    return Padding(
                      padding: const EdgeInsets.only(right: 2.0),
                      child: Icon(
                        Icons.star_rounded,
                        size: 16.0,
                        color: filled ? Colors.amber : colors.edge,
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              Text(
                item.quote,
                style: typo.body.copyWith(
                  fontSize: 13.5,
                  color: colors.body,
                  height: 1.5,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: QurafySpacing.space4),
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 28.0,
                    minHeight: 28.0,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.0,
                      vertical: 4.0,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusPill,
                      ),
                      border: Border.all(color: colors.edge, width: 1.0),
                    ),
                    child: Text(
                      item.initials,
                      style: typo.caption.copyWith(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w600,
                        color: colors.muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: QurafySpacing.space2),
                Text(
                  item.authorLabel,
                  style: typo.label.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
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

/// Kartu misi "Support Qurafy" yang memakai satu-satunya `QfPlanSurface` di
/// layar ini untuk menyampaikan dampak langganan bagi pengembangan Qurafy.
class _SupportMissionCard extends StatelessWidget {
  const _SupportMissionCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(LucideIcons.heartHandshake, size: 18.0, color: colors.ink),
            const SizedBox(width: QurafySpacing.space2),
            Expanded(
              child: Text(
                'Support Qurafy',
                style: typo.fontVoice.copyWith(
                  fontSize: 17.0,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          'Dengan berlangganan Qurafy PRO, kamu ikut menjaga teks mushaf, terjemahan, dan jadwal bacaan tetap gratis serta terus membangun Qurafy untuk semua muslim.',
          style: typo.body.copyWith(
            fontSize: 13.5,
            color: colors.body,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

/// Bagian kartu pilihan paket Pro yang sederhana dan ringkas (Tahunan / Bulanan)
/// sebelum menekan tombol utama `Mulai Gratis`.
class _SimplePlanPickerSection extends StatelessWidget {
  final SubscriptionPlansState state;
  final String? selectedPlanId;
  final ValueChanged<String> onSelectPlan;

  const _SimplePlanPickerSection({
    required this.state,
    required this.selectedPlanId,
    required this.onSelectPlan,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: QurafySpacing.space2,
          runSpacing: QurafySpacing.space1,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Pilih paket Pro',
              style: typo.heading.copyWith(
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            Text(
              kPlanPricePlaceholderNotice,
              style: typo.caption.copyWith(fontSize: 11.5, color: colors.muted),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        switch (state) {
          SubscriptionPlansLoaded(:final plans) => _buildPlanOptions(
            context,
            plans,
          ),
          SubscriptionPlansError(:final message) => _CatalogStatusBox(
            icon: LucideIcons.circleAlert,
            title: 'Paket belum dapat dimuat',
            subtitle: message,
            actionLabel: 'Muat ulang',
            onAction: context.read<SubscriptionPlansCubit>().load,
          ),
          _ => const _LoadingStatusBox(message: 'Memuat pilihan paket...'),
        },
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
      return _CatalogStatusBox(
        icon: LucideIcons.packageOpen,
        title: 'Belum ada paket berbayar yang aktif',
        subtitle: 'Silakan periksa kembali beberapa saat lagi.',
        actionLabel: 'Muat ulang',
        onAction: context.read<SubscriptionPlansCubit>().load,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < paid.length; i++) ...[
          _SimplePlanOptionCard(
            plan: paid[i],
            selected: paid[i].id == selectedPlanId,
            onTap: () => onSelectPlan(paid[i].id),
          ),
          if (i < paid.length - 1) const SizedBox(height: QurafySpacing.space3),
        ],
      ],
    );
  }
}

/// Kartu pilihan paket ringkas: indikator radio, nama paket, chip penghematan
/// pada paket unggulan, dan harga contoh beserta harga coret.
class _SimplePlanOptionCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool selected;
  final VoidCallback onTap;

  const _SimplePlanOptionCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final price = planPricePlaceholder(plan) ?? '-';
    final strikePrice = planStrikePricePlaceholder(plan);
    final period = planPeriodLabel(plan);

    return Semantics(
      selected: selected,
      button: true,
      label: '${plan.displayName}, $price per $period',
      child: Material(
        color: selected ? colors.accentFaint : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.0),
          side: BorderSide(
            color: selected ? colors.accent : colors.edge,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.0),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64.0),
            child: Padding(
              padding: QurafySpacing.all4,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _RadioIndicator(selected: selected),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: QurafySpacing.space2,
                          runSpacing: 4.0,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              plan.displayName,
                              style: typo.label.copyWith(
                                fontSize: 14.0,
                                fontWeight: FontWeight.w600,
                                color: colors.ink,
                              ),
                            ),
                            if (plan.highlighted)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8.0,
                                  vertical: 2.0,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.accentSoft,
                                  borderRadius: BorderRadius.circular(
                                    QurafySpacing.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  'Paling hemat',
                                  style: typo.caption.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: colors.accent,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4.0),
                        Wrap(
                          spacing: 6.0,
                          runSpacing: 2.0,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          children: [
                            Text(
                              price,
                              style: typo.heading.copyWith(
                                fontSize: 18.0,
                                fontWeight: FontWeight.w700,
                                color: colors.ink,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              '/ $period',
                              style: typo.caption.copyWith(
                                fontSize: 12.5,
                                color: colors.muted,
                              ),
                            ),
                            if (strikePrice != null)
                              Text(
                                strikePrice,
                                style: typo.caption.copyWith(
                                  fontSize: 12.0,
                                  color: colors.muted,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: colors.muted,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lingkaran indikator pilihan paket dengan rasio kontras non-teks >= 3:1.
class _RadioIndicator extends StatelessWidget {
  final bool selected;

  const _RadioIndicator({required this.selected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 20.0,
      height: 20.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? colors.accent : colors.faint,
          width: 1.6,
        ),
      ),
      child: selected
          ? Container(
              width: 10.0,
              height: 10.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.accent,
              ),
            )
          : null,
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
        borderRadius: BorderRadius.circular(16.0),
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
        borderRadius: BorderRadius.circular(16.0),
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

/// Bilah aksi bawah dengan CTA utama "Mulai Gratis", tombol lewati berarea
/// sentuh >= 48dp, dan catatan jaminan akses gratis (MR-21).
class _BottomActionDock extends StatelessWidget {
  final VoidCallback onPrimaryTap;
  final VoidCallback onSkipTap;

  const _BottomActionDock({
    required this.onPrimaryTap,
    required this.onSkipTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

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
                QfButton(
                  label: 'Mulai Gratis',
                  onPressed: onPrimaryTap,
                  variant: QfButtonVariant.primary,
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
                    'Masuk ke Beranda',
                    style: typo.label.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: colors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  'Teks mushaf, terjemahan, dan audio qari tetap gratis',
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

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_paywall_bottom_sheet.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/weekly_recap_helpers.dart';
import '../cubit/weekly_recap_cubit.dart';
import '../cubit/weekly_recap_state.dart';
import '../widgets/weekly_recap_banner.dart';
import '../widgets/weekly_recap_upsell_banner.dart';

class WeeklyRecapBannerHost extends StatefulWidget {
  const WeeklyRecapBannerHost({super.key});

  @override
  State<WeeklyRecapBannerHost> createState() => _WeeklyRecapBannerHostState();
}

class _WeeklyRecapBannerHostState extends State<WeeklyRecapBannerHost> {
  /// Dismiss banner Free hanya untuk sesi ini: banner muncul lagi di kunjungan
  /// berikutnya supaya ajakan tetap terlihat tanpa memaksa.
  bool _upsellDismissed = false;

  @override
  Widget build(BuildContext context) {
    final entitlementState = context.watch<EntitlementCubit>().state;
    final isPro = entitlementState.hasFeature(FeatureKeys.weeklyRecap);

    // Kedua varian — Pro dan Free — hanya muncul Senin 06:00+, sama seperti
    // rekap pekan lalu yang memang hidup seminggu sekali.
    if (!isWeeklyRecapVisible(DateTime.now())) {
      return const SizedBox.shrink();
    }

    // Pro: rekap pekan lalu sungguhan.
    if (isPro) {
      final weekStart = formatWeekStart(previousWeekStart(DateTime.now()));

      return BlocProvider(
        create: (_) => getIt<WeeklyRecapCubit>(),
        child: _WeeklyRecapBannerLoader(weekStart: weekStart),
      );
    }

    // Free: banner pengenalan fitur — bisa ditutup untuk sesi ini, lalu muncul
    // lagi di Senin berikutnya.
    if (_upsellDismissed) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
      child: WeeklyRecapUpsellBanner(
        onDismiss: () => setState(() => _upsellDismissed = true),
        onTapUpgrade: () => QfPaywallBottomSheet.show(context: context),
      ),
    );
  }
}

class _WeeklyRecapBannerLoader extends StatefulWidget {
  final String weekStart;

  const _WeeklyRecapBannerLoader({required this.weekStart});

  @override
  State<_WeeklyRecapBannerLoader> createState() =>
      _WeeklyRecapBannerLoaderState();
}

class _WeeklyRecapBannerLoaderState extends State<_WeeklyRecapBannerLoader> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cubit = context.read<WeeklyRecapCubit>();
    final dismissed = await cubit.isDismissed(widget.weekStart);
    if (!mounted || dismissed) return;
    await cubit.load(weekStart: widget.weekStart);
  }

  void _handleDismiss() {
    context.read<WeeklyRecapCubit>().dismiss(widget.weekStart);
  }

  void _handleTapDetail() {
    context.push('${AppRouter.weeklyRecapPath}?weekStart=${widget.weekStart}');
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WeeklyRecapCubit, WeeklyRecapState>(
      builder: (context, state) {
        // Banner hanya untuk **laporan berisi**. Pekan tanpa aktivitas tidak
        // dirender sama sekali — bukan kartu kosong berisi ajakan membaca.
        // Sebuah rekap yang tak punya apa-apa untuk dilaporkan memang bukan
        // laporan; menampilkan wadahnya justru mengubahnya jadi promosi.
        if (state is WeeklyRecapLoaded && !state.recap.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
            child: WeeklyRecapBanner(
              recap: state.recap,
              onDismiss: _handleDismiss,
              onTapDetail: _handleTapDetail,
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

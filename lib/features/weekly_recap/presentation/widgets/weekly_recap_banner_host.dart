import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/weekly_recap_helpers.dart';
import '../cubit/weekly_recap_cubit.dart';
import '../cubit/weekly_recap_state.dart';
import '../widgets/weekly_recap_banner.dart';

class WeeklyRecapBannerHost extends StatefulWidget {
  const WeeklyRecapBannerHost({super.key});

  @override
  State<WeeklyRecapBannerHost> createState() => _WeeklyRecapBannerHostState();
}

class _WeeklyRecapBannerHostState extends State<WeeklyRecapBannerHost> {
  @override
  Widget build(BuildContext context) {
    final entitlementState = context.watch<EntitlementCubit>().state;
    final isPro = switch (entitlementState) {
      EntitlementLoaded(entitlement: final e) => e.hasFeature(
        FeatureKeys.weeklyRecap,
      ),
      EntitlementError(fallback: final f) => f.hasFeature(
        FeatureKeys.weeklyRecap,
      ),
      _ => false,
    };

    // Pro + Monday-from-06:00 gate — rekap pekan lalu hanya untuk Pro, dan
    // baru muncul Senin pagi (lihat [isWeeklyRecapVisible]).
    if (!isPro || !isWeeklyRecapVisible(DateTime.now())) {
      return const SizedBox.shrink();
    }

    final weekStart = formatWeekStart(previousWeekStart(DateTime.now()));

    return BlocProvider(
      create: (_) => getIt<WeeklyRecapCubit>(),
      child: _WeeklyRecapBannerLoader(weekStart: weekStart),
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
        if (state is WeeklyRecapLoaded) {
          return Padding(
            padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
            child: WeeklyRecapBanner(
              recap: state.recap,
              onDismiss: _handleDismiss,
              onTapDetail: _handleTapDetail,
            ),
          );
        }

        if (state is WeeklyRecapEmpty) {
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

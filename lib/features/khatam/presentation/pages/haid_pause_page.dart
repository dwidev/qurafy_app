import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../haid/domain/entities/haid_pause.dart';
import '../../../haid/presentation/bloc/haid_cubit.dart';
import '../../../haid/presentation/bloc/haid_state.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../widgets/haid_finish_target_dialog.dart';
import '../widgets/haid_pause_view.dart';

/// Halaman penuh Haid Pause yang menggantikan Khatam Planner selama periode
/// haid terbuka.
///
/// Seluruh tampilan visual berasal dari [HaidPauseView] dan
/// [HaidFinishTargetDialog]; halaman ini hanya menjembatani state haid dan
/// rencana khatam ke aksi.
class HaidPausePage extends StatelessWidget {
  static const String path = '/haid/pause';

  const HaidPausePage({super.key});

  Future<void> _endHaid(
    BuildContext context,
    HaidState haid,
    HaidPausePlanInfo? plan,
  ) async {
    if (haid.isLoading || !haid.isActive) return;
    final today = DateTime.now();
    final active = haid.activePeriod;
    // Siklus 1 hari (mulai & selesai hari yang sama) tidak valid: batalkan.
    if (active != null &&
        HaidPauseCalculator.dateOnly(active.startedOn) ==
            HaidPauseCalculator.dateOnly(today)) {
      final ok = await context.read<HaidCubit>().deleteCycle(active);
      if (!ok && context.mounted) {
        QfSnackBar.error(context, context.l10n.haidFinishFailed);
      }
      return;
    }
    final language = Localizations.localeOf(context).languageCode;
    // Tanpa rencana aktif, selesai haid langsung tanpa dialog atur target.
    if (plan == null) {
      final ok = await context.read<HaidCubit>().endHaid(
        HaidPlanAdjustment.keep,
        language: language,
      );
      if (!ok && context.mounted) {
        QfSnackBar.error(context, context.l10n.haidFinishFailed);
      }
      return;
    }
    final haidDays = haid.activeDurationUntil(today);
    final adjustment = await HaidFinishTargetDialog.show(
      context,
      data: HaidFinishTargetDialogData(
        haidDays: haidDays,
        planName: plan.name,
        originalTargetDate: plan.targetDate,
        shiftedTargetDate: plan.targetDate.add(Duration(days: haidDays)),
      ),
    );
    if (adjustment == null || !context.mounted) return;

    final ok = await context.read<HaidCubit>().endHaid(switch (adjustment) {
      HaidTargetAdjustment.keepOriginalTarget => HaidPlanAdjustment.keep,
      HaidTargetAdjustment.shiftTarget => HaidPlanAdjustment.shift,
    }, language: language);
    if (!ok && context.mounted) {
      QfSnackBar.error(context, context.l10n.haidFinishFailed);
    }
  }

  HaidPauseViewData _viewData(
    HaidState haid,
    HaidPausePlanInfo? plan, {
    required bool isSubmitting,
  }) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start = haid.activeStart ?? todayDate;
    final estimatedEnd = haid.estimatedEnd;
    final isPastEstimate =
        estimatedEnd != null && todayDate.isAfter(estimatedEnd);
    final overdueDays = estimatedEnd == null
        ? null
        : todayDate.difference(estimatedEnd).inDays;

    return HaidPauseViewData(
      currentDay: haid.activeDay,
      startedOn: start,
      estimatedEndDate: estimatedEnd,
      estimatedDurationDays: haid.periodLengthDays,
      isPastEstimate: isPastEstimate,
      overdueDays: overdueDays,
      activePlan: plan,
      isSubmitting: isSubmitting,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return BlocBuilder<HaidCubit, HaidState>(
      builder: (context, haid) {
        return Scaffold(
          backgroundColor: colors.paper,
          appBar: AppBar(
            backgroundColor: colors.paper,
            elevation: 0.0,
            scrolledUnderElevation: 0.0,
            leading: IconButton(
              icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
              onPressed: () => context.pop(),
            ),
            title: Text(
              l10n.haidPauseTitle,
              style: typography.heading.copyWith(
                color: colors.ink,
                fontSize: 18.0,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: BlocBuilder<KhatamPlanBloc, KhatamPlanState>(
              builder: (context, planState) {
                if (!haid.isActive) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        l10n.haidStatusInactive,
                        textAlign: TextAlign.center,
                        style: typography.body.copyWith(
                          color: colors.muted,
                          fontSize: 14.0,
                        ),
                      ),
                    ),
                  );
                }

                final planStateLoaded = planState is KhatamPlanLoaded
                    ? planState
                    : null;
                final plan = planStateLoaded?.plan;
                final overview = planStateLoaded?.overview;
                final planInfo = plan == null
                    ? null
                    : HaidPausePlanInfo(
                        name: plan.name,
                        completedDays: overview?.currentDay ?? 0,
                        totalDays: overview?.totalDays ?? plan.targetDays,
                        progressPercentage: overview?.progressPercentage ?? 0.0,
                        targetDate: plan.targetDate,
                      );

                return HaidPauseView(
                  data: _viewData(haid, planInfo, isSubmitting: haid.isLoading),
                  onEndHaid: () => _endHaid(context, haid, planInfo),
                  onOpenTracker: () => context.push(AppRouter.haidTrackerPath),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

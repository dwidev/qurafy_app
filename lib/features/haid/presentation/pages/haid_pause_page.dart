import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import '../../../khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import '../bloc/haid_cubit.dart';
import '../bloc/haid_state.dart';
import '../widgets/haid_date_formatter.dart';
import '../widgets/haid_end_adjustment_dialog.dart';

/// Halaman Haid Pause yang menggantikan konten Khatam Planner selama periode
/// haid terbuka.
///
/// Menampilkan status haid aktif (hari ke-N, tanggal mulai, perkiraan selesai
/// H), aksi "Selesai haid" dengan pilihan penyesuaian rencana, akses tracker
/// haid, serta ringkasan rencana khatam pengguna.
class HaidPausePage extends StatelessWidget {
  static const String path = '/haid/pause';

  const HaidPausePage({super.key});

  Future<void> _endHaid(BuildContext context, HaidState state) async {
    if (state.isLoading) return;
    final shiftDays = state.activeDurationUntil(DateTime.now());
    final adjustment = await HaidEndAdjustmentDialog.show(
      context,
      shiftDays: shiftDays,
    );
    if (adjustment == null || !context.mounted) return;

    final language = Localizations.localeOf(context).languageCode;
    final ok = await context.read<HaidCubit>().endHaid(
      adjustment,
      language: language,
    );
    if (!ok && context.mounted) {
      QfSnackBar.error(context, context.l10n.haidEndAdjustmentFailed);
    }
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
                final plan = planState is KhatamPlanLoaded
                    ? planState.plan
                    : null;
                final overview = planState is KhatamPlanLoaded
                    ? planState.overview
                    : null;

                if (!haid.isActive) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(QurafySpacing.space6),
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

                final start = haid.activeStart!;
                final estimatedEnd = haid.estimatedEnd!;
                final today = DateTime.now();
                final pastEstimate =
                    DateTime(today.year, today.month, today.day).isAfter(
                      DateTime(
                        estimatedEnd.year,
                        estimatedEnd.month,
                        estimatedEnd.day,
                      ),
                    );

                final currentDay = overview?.currentDay ?? 0;
                final totalDays = overview?.totalDays ?? plan?.targetDays ?? 0;
                final percent = (overview?.progressPercentage ?? 0).round();

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    QurafySpacing.space5,
                    QurafySpacing.space4,
                    QurafySpacing.space5,
                    QurafySpacing.space8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QfSurfaceCard(
                        radius: 20.0,
                        padding: const EdgeInsets.all(QurafySpacing.space5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.haidCycleDayActive(
                                haid.activeDay < 1 ? 1 : haid.activeDay,
                              ),
                              style: typography.heading.copyWith(
                                color: colors.ink,
                                fontSize: 26.0,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: QurafySpacing.space2),
                            Text(
                              l10n.haidPauseStartedOn(
                                HaidDateFormatter.dayMonth(context, start),
                              ),
                              style: typography.body.copyWith(
                                color: colors.muted,
                                fontSize: 14.0,
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              l10n.haidPauseEstimatedEnd(
                                HaidDateFormatter.dayMonth(
                                  context,
                                  estimatedEnd,
                                ),
                              ),
                              style: typography.body.copyWith(
                                color: colors.muted,
                                fontSize: 14.0,
                              ),
                            ),
                            if (pastEstimate) ...[
                              const SizedBox(height: QurafySpacing.space2),
                              Text(
                                l10n.haidPausePastEstimate,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                            const SizedBox(height: QurafySpacing.space5),
                            QfButton(
                              key: const ValueKey('haid_pause_end_button'),
                              label: l10n.haidActionEnd,
                              variant: QfButtonVariant.primary,
                              size: QfButtonSize.lg,
                              expand: true,
                              onPressed: haid.isLoading
                                  ? null
                                  : () => _endHaid(context, haid),
                            ),
                            const SizedBox(height: QurafySpacing.space2),
                            QfButton(
                              key: const ValueKey('haid_pause_open_tracker'),
                              label: l10n.haidPauseOpenTracker,
                              variant: QfButtonVariant.ghost,
                              size: QfButtonSize.md,
                              expand: true,
                              onPressed: () =>
                                  context.push(AppRouter.haidTrackerPath),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space4),
                      QfSurfaceCard(
                        radius: 20.0,
                        padding: const EdgeInsets.all(QurafySpacing.space5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.haidPausePlanTitle,
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: QurafySpacing.space2),
                            if (plan != null) ...[
                              Text(
                                plan.name,
                                style: typography.heading.copyWith(
                                  color: colors.ink,
                                  fontSize: 17.0,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space1),
                              Text(
                                l10n.haidPausePlanProgress(
                                  currentDay,
                                  totalDays,
                                  percent,
                                ),
                                style: typography.body.copyWith(
                                  color: colors.body,
                                  fontSize: 14.0,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                l10n.haidPausePlanTarget(
                                  HaidDateFormatter.dayMonth(
                                    context,
                                    plan.targetDate,
                                  ),
                                ),
                                style: typography.body.copyWith(
                                  color: colors.muted,
                                  fontSize: 14.0,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space3),
                              Text(
                                l10n.haidPausePlanPaused,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ] else
                              Text(
                                l10n.haidPauseNoPlan,
                                style: typography.body.copyWith(
                                  color: colors.muted,
                                  fontSize: 14.0,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

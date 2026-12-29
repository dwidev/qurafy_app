import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_snack_bar.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';

import '../../domain/entities/haid_pause.dart';
import '../bloc/haid_cubit.dart';
import '../bloc/haid_state.dart';
import '../widgets/haid_calendar_card.dart';
import '../widgets/haid_chronicle_section.dart';
import '../widgets/haid_hero_card.dart';
import '../widgets/haid_metrics_strip.dart';
import '../widgets/haid_preferences_sheet.dart';
import '../widgets/haid_activation_overlay.dart';
import '../../../khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import '../../../khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import '../../../khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import '../../../khatam/presentation/widgets/haid_finish_target_dialog.dart';

/// Halaman tracker haid dengan basis identitas visual Qurafy yang bersih dan
/// aksen merah selektif khusus elemen siklus haid.
///
/// Semua data dimuat dari API saat halaman dibuka. Kegagalan API tampil sebagai
/// state error dengan tombol coba lagi tanpa cadangan lokal.
class HaidTrackerPage extends StatefulWidget {
  final HaidCubit? cubit;

  const HaidTrackerPage({super.key, this.cubit});

  static const String path = '/settings/haid';

  @override
  State<HaidTrackerPage> createState() => _HaidTrackerPageState();
}

class _HaidTrackerPageState extends State<HaidTrackerPage> {
  bool _activationPrompted = false;

  HaidCubit _resolveCubit() {
    return widget.cubit ?? context.read<HaidCubit>();
  }

  @override
  void initState() {
    super.initState();
    final cubit = _resolveCubit();
    unawaited(cubit.load());
  }

  Future<bool> _hasActiveKhatamPlan() async {
    final planBloc = context.read<KhatamPlanBloc?>();
    if (planBloc == null) return true;
    final current = planBloc.state;
    if (current is KhatamPlanLoaded) return true;
    if (current is KhatamPlanEmpty) return false;
    final completer = Completer<void>();
    planBloc.add(
      LoadActivePlanOverviewEvent(
        language: Localizations.localeOf(context).languageCode,
        completer: completer,
      ),
    );
    try {
      await completer.future.timeout(const Duration(seconds: 5));
    } catch (_) {}
    return planBloc.state is! KhatamPlanEmpty;
  }

  Future<void> _endHaid(HaidCubit cubit) async {
    if (cubit.state.isLoading) return;
    final active = cubit.state.activePeriod;
    final now = DateTime.now();
    // Siklus 1 hari (mulai & selesai di hari yang sama) tidak valid: batalkan
    // periode tanpa dialog target dan tanpa mengubah rencana khatam.
    if (active != null &&
        HaidPauseCalculator.dateOnly(active.startedOn) ==
            HaidPauseCalculator.dateOnly(now)) {
      final ok = await cubit.deleteCycle(active);
      if (!ok && mounted) {
        QfSnackBar.error(context, context.l10n.haidFinishFailed);
      }
      return;
    }
    final hasPlan = await _hasActiveKhatamPlan();
    if (!mounted) return;
    final language = Localizations.localeOf(context).languageCode;
    if (!hasPlan) {
      final ok = await cubit.endHaid(
        HaidPlanAdjustment.keep,
        language: language,
      );
      if (!ok && mounted) {
        QfSnackBar.error(context, context.l10n.haidFinishFailed);
      }
      return;
    }
    final shiftDays = cubit.state.activeDurationUntil(now);
    final adjustment = await HaidFinishTargetDialog.show(
      context,
      data: HaidFinishTargetDialogData(haidDays: shiftDays),
    );
    if (adjustment == null || !mounted) return;
    final ok = await cubit.endHaid(switch (adjustment) {
      HaidTargetAdjustment.keepOriginalTarget => HaidPlanAdjustment.keep,
      HaidTargetAdjustment.shiftTarget => HaidPlanAdjustment.shift,
    }, language: language);
    if (!ok && mounted) {
      QfSnackBar.error(context, context.l10n.haidFinishFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final cubit = _resolveCubit();

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          l10n.haidTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink,
            fontSize: 18.0,
            letterSpacing: -0.2,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: QurafySpacing.space3),
            child: IconButton(
              tooltip: l10n.haidPreferencesTitle,
              constraints: const BoxConstraints(
                minWidth: 44.0,
                minHeight: 44.0,
              ),
              padding: EdgeInsets.zero,
              icon: Container(
                width: 38.0,
                height: 38.0,
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.edgeSoft),
                ),
                child: Icon(
                  LucideIcons.slidersHorizontal,
                  size: 16.0,
                  color: colors.ink,
                ),
              ),
              onPressed: () => showHaidPreferencesSheet(context, cubit: cubit),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<HaidCubit, HaidState>(
          bloc: cubit,
          builder: (context, state) {
            final hasData = state.periods.isNotEmpty;
            if (state.isLoading && !hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.hasError && !hasData) {
              return _HaidErrorState(onRetry: cubit.retry);
            }
            if (!state.enabled) {
              if (!_activationPrompted && !state.isLoading) {
                _activationPrompted = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && !cubit.isClosed) {
                    unawaited(
                      HaidActivationOverlay.show(context, cubit: cubit),
                    );
                  }
                });
              }
              return _HaidDisabledState(
                onActivate: () => unawaited(
                  HaidActivationOverlay.show(context, cubit: cubit),
                ),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space3,
                QurafySpacing.space5,
                QurafySpacing.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.hasError) ...[
                    _HaidInlineError(onRetry: cubit.retry),
                    const SizedBox(height: QurafySpacing.space4),
                  ],
                  HaidHeroCard(
                    state: state,
                    onPrimaryAction: () {
                      if (state.isActive) {
                        unawaited(_endHaid(cubit));
                      } else {
                        unawaited(cubit.startToday());
                      }
                    },
                  ),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidMetricsStrip(state: state),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidCalendarCard(state: state),
                  const SizedBox(height: QurafySpacing.space8),
                  HaidChronicleSection(state: state, cubit: cubit),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidPreferencesEntryCard(
                    state: state,
                    onTap: () =>
                        showHaidPreferencesSheet(context, cubit: cubit),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// State error penuh saat belum ada data sama sekali.
class _HaidErrorState extends StatelessWidget {
  final Future<void> Function() onRetry;

  const _HaidErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.cloudOff, size: 28.0, color: colors.muted),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              l10n.haidLoadFailedTitle,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              l10n.haidLoadFailedBody,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                height: 1.45,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(
              label: l10n.haidRetryAction,
              variant: QfButtonVariant.secondary,
              onPressed: () => unawaited(onRetry()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner ringkas saat muat ulang gagal padahal data lama masih tampil.
class _HaidInlineError extends StatelessWidget {
  final Future<void> Function() onRetry;

  const _HaidInlineError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edge),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.cloudOff, size: 16.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              l10n.haidLoadFailedBody,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          TextButton(
            onPressed: () => unawaited(onRetry()),
            child: Text(
              l10n.haidRetryAction,
              style: typography.label.copyWith(
                color: colors.ink,
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HaidDisabledState extends StatelessWidget {
  const _HaidDisabledState({required this.onActivate});

  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.moon, size: 40.0, color: colors.muted),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              l10n.haidActivationTitle,
              textAlign: TextAlign.center,
              style: typography.heading.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              l10n.haidActivationBody,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(color: colors.muted),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(label: l10n.haidActivationAction, onPressed: onActivate),
          ],
        ),
      ),
    );
  }
}

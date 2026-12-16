import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/qf_snack_bar.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_pause.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/haid_finish_target_dialog.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';

import '../bloc/haid_cubit.dart';
import '../bloc/haid_state.dart';

/// Membuka bottom sheet preferensi notifikasi dan pemberitahuan bacaan siklus
/// dengan permukaan netral khas Qurafy serta sakelar aktif hijau brand Qurafy.
Future<void> showHaidPreferencesSheet(
  BuildContext context, {
  required HaidCubit cubit,
}) {
  final colors = context.colors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
    ),
    builder: (_) => HaidPreferencesSheet(cubit: cubit),
  );
}

/// Baris pintu masuk menuju pengaturan notifikasi & pemberitahuan bacaan.
class HaidPreferencesEntryCard extends StatelessWidget {
  final HaidState state;
  final VoidCallback onTap;

  const HaidPreferencesEntryCard({
    super.key,
    required this.state,
    required this.onTap,
  });

  String _summaryText(BuildContext context) {
    final l10n = context.l10n;
    if (state.remindersEnabled && state.quranNoticeEnabled) {
      return l10n.haidPreferencesAllOn;
    }
    if (state.remindersEnabled) return l10n.haidPreferencesReminderOnly;
    if (state.quranNoticeEnabled) return l10n.haidPreferencesQuranOnly;
    return l10n.haidPreferencesAllOff;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 18.0,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40.0),
        child: Row(
          children: [
            Container(
              width: 38.0,
              height: 38.0,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Icon(
                LucideIcons.slidersHorizontal,
                size: 16.0,
                color: colors.ink,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.haidPreferencesTitle,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    _summaryText(context),
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              l10n.haidPreferencesAction,
              style: typography.label.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: QurafySpacing.space1),
            Icon(LucideIcons.chevronRight, size: 16.0, color: colors.muted),
          ],
        ),
      ),
    );
  }
}

/// Sheet preferensi siklus dengan sakelar aktif hijau (`colors.accent`) untuk
/// pengingat siklus dan pemberitahuan bacaan.
class HaidPreferencesSheet extends StatefulWidget {
  final HaidCubit cubit;

  const HaidPreferencesSheet({super.key, required this.cubit});

  @override
  State<HaidPreferencesSheet> createState() => _HaidPreferencesSheetState();
}

class _HaidPreferencesSheetState extends State<HaidPreferencesSheet> {
  bool _settingsRequested = false;
  bool? _pendingTrackerEnabled;
  bool? _pendingQuranNotice;

  HaidCubit get _cubit => widget.cubit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sakelar tidak boleh mati hanya karena settings belum termuat.
    if (_settingsRequested) return;
    _settingsRequested = true;
    if (context.read<SettingsBloc>().state is! SettingsLoaded) {
      context.read<SettingsBloc>().add(const LoadSettingsEvent());
    }
  }

  Future<void> _onTrackerToggled(bool value) async {
    if (!value && _cubit.state.isActive) {
      final shiftDays = _cubit.state.activeDurationUntil(DateTime.now());
      final adjustment = await HaidFinishTargetDialog.show(
        context,
        data: HaidFinishTargetDialogData(haidDays: shiftDays),
      );
      if (adjustment == null || !mounted) return;
      final language = Localizations.localeOf(context).languageCode;
      final ok = await _cubit.endHaid(switch (adjustment) {
        HaidTargetAdjustment.keepOriginalTarget => HaidPlanAdjustment.keep,
        HaidTargetAdjustment.shiftTarget => HaidPlanAdjustment.shift,
      }, language: language);
      if (!mounted) return;
      if (!ok) {
        QfSnackBar.error(context, context.l10n.haidFinishFailed);
        return;
      }
      // Selesai haid sudah tersimpan; matikan tracker dan bersihkan state
      // in-memory agar tidak ada panggilan API haid setelah nonaktif.
      _cubit.reset();
    }
    _persistTrackerEnabled(value);
  }

  void _persistTrackerEnabled(bool value) {
    final bloc = context.read<SettingsBloc>();
    final settingsState = bloc.state;
    if (settingsState is SettingsLoaded) {
      final current = settingsState.settings;
      bloc.add(
        UpdateSettingsEvent(current.copyWith(haidEnabled: value)),
      );
      if (!value) {
        _cubit.applySettings(
          enabled: false,
          quranNoticeEnabled: current.haidQuranNotice,
          periodLengthDays: current.periodLengthDays,
        );
      }
    } else {
      _pendingTrackerEnabled = value;
      bloc.add(const LoadSettingsEvent());
    }
  }

  void _persistQuranNotice(bool value) {
    final bloc = context.read<SettingsBloc>();
    final settingsState = bloc.state;
    if (settingsState is SettingsLoaded) {
      bloc.add(
        UpdateSettingsEvent(
          settingsState.settings.copyWith(haidQuranNotice: value),
        ),
      );
    } else {
      _pendingQuranNotice = value;
      bloc.add(const LoadSettingsEvent());
    }
  }

  void _applyPending(SettingsLoaded loaded) {
    final bloc = context.read<SettingsBloc>();
    var next = loaded.settings;
    var changed = false;
    final pendingTracker = _pendingTrackerEnabled;
    if (pendingTracker != null) {
      _pendingTrackerEnabled = null;
      next = next.copyWith(haidEnabled: pendingTracker);
      changed = true;
      if (!pendingTracker) {
        _cubit.reset();
      }
    }
    final pendingQuran = _pendingQuranNotice;
    if (pendingQuran != null) {
      _pendingQuranNotice = null;
      next = next.copyWith(haidQuranNotice: pendingQuran);
      changed = true;
    }
    if (changed) bloc.add(UpdateSettingsEvent(next));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return BlocListener<SettingsBloc, SettingsState>(
      listenWhen: (previous, current) =>
          current is SettingsLoaded &&
          (current.saveError != null ||
              _pendingTrackerEnabled != null ||
              _pendingQuranNotice != null),
      listener: (context, state) {
        if (state is! SettingsLoaded) return;
        if (state.saveError != null) {
          QfSnackBar.error(
            context,
            state.saveError!.isEmpty ? l10n.errorGeneric : state.saveError!,
          );
          return;
        }
        _applyPending(state);
      },
      child: SafeArea(
        top: false,
        child: BlocBuilder<HaidCubit, HaidState>(
          bloc: _cubit,
          builder: (context, state) {
            final settingsState = context.watch<SettingsBloc>().state;
            final settings = settingsState is SettingsLoaded
                ? settingsState.settings
                : null;
            final trackerEnabled = settings?.haidEnabled ?? state.enabled;
            final quranNoticeEnabled =
                settings?.haidQuranNotice ?? state.quranNoticeEnabled;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space3,
                QurafySpacing.space5,
                QurafySpacing.space6,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36.0,
                      height: 4.0,
                      decoration: BoxDecoration(
                        color: colors.edge,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.haidPreferencesTitle,
                          style: typography.heading.copyWith(
                            color: colors.ink,
                            fontSize: 18.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.haidCloseSheet,
                        onPressed: () => Navigator.of(context).pop(),
                        constraints: const BoxConstraints(
                          minWidth: 44.0,
                          minHeight: 44.0,
                        ),
                        padding: EdgeInsets.zero,
                        icon: Container(
                          width: 36.0,
                          height: 36.0,
                          decoration: BoxDecoration(
                            color: colors.edgeSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            LucideIcons.x,
                            size: 16.0,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  _GreenPreferenceSwitchRow(
                    switchKey: const ValueKey('haid_pref_enabled_switch'),
                    title: l10n.haidEnableTitle,
                    subtitle: l10n.haidEnableSubtitle,
                    value: trackerEnabled,
                    onChanged: _onTrackerToggled,
                  ),
                  Divider(height: 1.0, color: colors.edgeSoft),
                  _GreenPreferenceSwitchRow(
                    switchKey: const ValueKey('haid_pref_quran_switch'),
                    title: l10n.haidQuranNoticeTitle,
                    subtitle: l10n.haidQuranNoticeSubtitle,
                    value: quranNoticeEnabled,
                    onChanged: _persistQuranNotice,
                  ),
                  Divider(height: 1.0, color: colors.edgeSoft),
                  _GreenPreferenceSwitchRow(
                    switchKey: const ValueKey('haid_pref_reminders_switch'),
                    title: l10n.haidReminderTitle,
                    subtitle: l10n.haidReminderSubtitle,
                    value: state.remindersEnabled,
                    onChanged: _cubit.setRemindersEnabled,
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

class _GreenPreferenceSwitchRow extends StatelessWidget {
  final Key? switchKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _GreenPreferenceSwitchRow({
    this.switchKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Switch(
            key: switchKey,
            value: value,
            onChanged: onChanged,
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return colors.onAccent;
              return colors.muted;
            }),
            trackColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return colors.accent;
              return colors.edgeSoft;
            }),
            trackOutlineColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return Colors.transparent;
              }
              return colors.edge;
            }),
          ),
        ],
      ),
    );
  }
}

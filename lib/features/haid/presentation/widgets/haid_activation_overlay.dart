import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

import '../bloc/haid_cubit.dart';

/// Overlay penjelasan tracker haid yang tampil saat tracker belum aktif.
///
/// Mengikuti bahasa visual overlay Qurafy: blur penuh, monokrom, tanpa kartu
/// berwarna. Setelah pengguna menekan "Aktifkan", overlay menampilkan langkah
/// setup lama haid, panjang siklus, dan tanggal mulai haid terakhir sebelum
/// menyimpan pengaturan ke server.
class HaidActivationOverlay extends StatefulWidget {
  final HaidCubit cubit;
  final int initialPeriodDays;
  final int initialCycleDays;

  const HaidActivationOverlay({
    super.key,
    required this.cubit,
    required this.initialPeriodDays,
    required this.initialCycleDays,
  });

  static Future<bool?> show(BuildContext context, {required HaidCubit cubit}) {
    final state = cubit.state;
    return QfBlurOverlay.show<bool>(
      context,
      dismissible: true,
      semanticsLabel: context.l10n.haidActivationTitle,
      child: Theme(
        data: QurafyTheme.dark,
        child: HaidActivationOverlay(
          cubit: cubit,
          initialPeriodDays: state.averagePeriodDays.clamp(3, 10),
          initialCycleDays: state.averageCycleDays.clamp(21, 40),
        ),
      ),
    );
  }

  @override
  State<HaidActivationOverlay> createState() => _HaidActivationOverlayState();
}

class _HaidActivationOverlayState extends State<HaidActivationOverlay> {
  static const double _maxContentWidth = 420.0;

  int _step = 0;
  late int _periodDays = widget.initialPeriodDays;
  late int _cycleDays = widget.initialCycleDays;
  late DateTime _lastStart = DateTime.now().subtract(const Duration(days: 14));
  bool _submitting = false;
  String? _error;

  void _shiftPeriod(int delta) {
    setState(() {
      _periodDays = (_periodDays + delta).clamp(3, 10);
    });
  }

  void _shiftCycle(int delta) {
    setState(() {
      _cycleDays = (_cycleDays + delta).clamp(21, 40);
    });
  }

  Future<void> _pickLastStart() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastStart,
      firstDate: today.subtract(const Duration(days: 400)),
      lastDate: today,
      helpText: context.l10n.onboardingProfileHaidLastStart,
      builder: (pickerContext, child) {
        final theme = Theme.of(pickerContext);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: Colors.white,
              onPrimary: Colors.black,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _lastStart = picked);
  }

  Future<void> _activate() async {
    if (_submitting) return;
    final failedMessage = context.l10n.haidActivationFailed;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final activated = await widget.cubit.activateTracker(
      periodDays: _periodDays,
      cycleDays: _cycleDays,
      lastStart: _lastStart,
    );
    if (!mounted) return;
    if (activated) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _submitting = false;
      _error = failedMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return PopScope(
      canPop: !_submitting,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space5,
            vertical: QurafySpacing.space6,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: AnimatedSwitcher(
                        duration: duration,
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _step == 0
                            ? _IntroContent(
                                key: const ValueKey('haid_activation_intro'),
                              )
                            : _SetupContent(
                                key: const ValueKey('haid_activation_setup'),
                                periodDays: _periodDays,
                                cycleDays: _cycleDays,
                                lastStart: _lastStart,
                                submitting: _submitting,
                                error: _error,
                                onPeriodShift: _shiftPeriod,
                                onCycleShift: _shiftCycle,
                                onPickLastStart: _pickLastStart,
                                onActivate: _activate,
                                onBack: () => setState(() {
                                  _step = 0;
                                  _error = null;
                                }),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  if (_step == 0) ...[
                    QfButton(
                      key: const ValueKey('haid_activation_enable'),
                      label: context.l10n.haidActivationAction,
                      variant: QfButtonVariant.light,
                      size: QfButtonSize.lg,
                      expand: true,
                      pill: true,
                      onPressed: () => setState(() => _step = 1),
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    Center(
                      child: TextButton(
                        key: const ValueKey('haid_activation_cancel'),
                        onPressed: () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(88.0, 48.0),
                          foregroundColor: context.colors.muted,
                        ),
                        child: Text(
                          context.l10n.haidActivationCancel,
                          style: context.typography.body.copyWith(
                            color: context.colors.muted,
                            fontSize: 15.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    QfButton(
                      key: const ValueKey('haid_activation_confirm'),
                      label: context.l10n.haidActivationConfirm,
                      variant: QfButtonVariant.light,
                      size: QfButtonSize.lg,
                      expand: true,
                      pill: true,
                      onPressed: _submitting ? null : _activate,
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    Center(
                      child: TextButton(
                        key: const ValueKey('haid_activation_back'),
                        onPressed: _submitting
                            ? null
                            : () => setState(() {
                                _step = 0;
                                _error = null;
                              }),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(88.0, 48.0),
                          foregroundColor: context.colors.muted,
                        ),
                        child: Text(
                          context.l10n.haidActivationBack,
                          style: context.typography.body.copyWith(
                            color: context.colors.muted,
                            fontSize: 15.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroContent extends StatelessWidget {
  const _IntroContent({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(LucideIcons.calendarHeart, size: 34.0, color: colors.ink),
        const SizedBox(height: QurafySpacing.space5),
        Text(
          l10n.haidActivationTitle,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 30.0,
            fontWeight: FontWeight.w600,
            height: 1.15,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        Text(
          l10n.haidActivationBody,
          style: typography.body.copyWith(
            color: colors.muted,
            fontSize: 15.0,
            height: 1.5,
          ),
        ),
        const SizedBox(height: QurafySpacing.space6),
        _FeatureRow(
          icon: LucideIcons.bellOff,
          title: l10n.haidActivationPauseTitle,
          body: l10n.haidActivationPauseBody,
        ),
        const SizedBox(height: QurafySpacing.space4),
        _FeatureRow(
          icon: LucideIcons.calendarDays,
          title: l10n.haidActivationCycleTitle,
          body: l10n.haidActivationCycleBody,
        ),
        const SizedBox(height: QurafySpacing.space4),
        _FeatureRow(
          icon: LucideIcons.shieldCheck,
          title: l10n.haidActivationPrivacyTitle,
          body: l10n.haidActivationPrivacyBody,
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _FeatureRow({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34.0,
          height: 34.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: colors.ink.withValues(alpha: 0.24)),
          ),
          child: Icon(icon, size: 16.0, color: colors.ink),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                body,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SetupContent extends StatelessWidget {
  final int periodDays;
  final int cycleDays;
  final DateTime lastStart;
  final bool submitting;
  final String? error;
  final void Function(int delta) onPeriodShift;
  final void Function(int delta) onCycleShift;
  final VoidCallback onPickLastStart;
  final VoidCallback onActivate;
  final VoidCallback onBack;

  const _SetupContent({
    super.key,
    required this.periodDays,
    required this.cycleDays,
    required this.lastStart,
    required this.submitting,
    required this.error,
    required this.onPeriodShift,
    required this.onCycleShift,
    required this.onPickLastStart,
    required this.onActivate,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.haidActivationSetupTitle,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 26.0,
            fontWeight: FontWeight.w600,
            height: 1.18,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          l10n.haidActivationSetupBody,
          style: typography.body.copyWith(
            color: colors.muted,
            fontSize: 14.5,
            height: 1.5,
          ),
        ),
        const SizedBox(height: QurafySpacing.space5),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18.0),
            border: Border.all(color: colors.ink.withValues(alpha: 0.18)),
          ),
          child: Column(
            children: [
              _DateSetupRow(
                label: l10n.onboardingProfileHaidLastStart,
                value: l10n.onboardingProfileDateFormat(
                  lastStart.day,
                  lastStart.month,
                  lastStart.year,
                ),
                onTap: submitting ? null : onPickLastStart,
              ),
              Divider(
                height: 1.0,
                color: colors.ink.withValues(alpha: 0.14),
              ),
              _StepperSetupRow(
                label: l10n.onboardingProfileHaidLength,
                value: l10n.onboardingProfileDays(periodDays),
                decreaseKey: const ValueKey('haid_activation_period_decrease'),
                increaseKey: const ValueKey('haid_activation_period_increase'),
                onDecrease: !submitting && periodDays > 3
                    ? () => onPeriodShift(-1)
                    : null,
                onIncrease: !submitting && periodDays < 10
                    ? () => onPeriodShift(1)
                    : null,
              ),
              Divider(
                height: 1.0,
                color: colors.ink.withValues(alpha: 0.14),
              ),
              _StepperSetupRow(
                label: l10n.onboardingProfileCycleLength,
                value: l10n.onboardingProfileDays(cycleDays),
                decreaseKey: const ValueKey('haid_activation_cycle_decrease'),
                increaseKey: const ValueKey('haid_activation_cycle_increase'),
                onDecrease: !submitting && cycleDays > 21
                    ? () => onCycleShift(-1)
                    : null,
                onIncrease: !submitting && cycleDays < 40
                    ? () => onCycleShift(1)
                    : null,
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: QurafySpacing.space3),
          Text(
            error!,
            textAlign: TextAlign.center,
            style: typography.caption.copyWith(
              color: colors.ink,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _DateSetupRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _DateSetupRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      key: const ValueKey('haid_activation_last_start'),
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(18.0)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space4,
        ),
        child: Row(
          children: [
            Icon(LucideIcons.calendarDays, size: 18.0, color: colors.ink),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    value,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 16.0, color: colors.muted),
          ],
        ),
      ),
    );
  }
}

class _StepperSetupRow extends StatelessWidget {
  final String label;
  final String value;
  final Key decreaseKey;
  final Key increaseKey;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  const _StepperSetupRow({
    required this.label,
    required this.value,
    required this.decreaseKey,
    required this.increaseKey,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  value,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          _StepButton(
            key: decreaseKey,
            icon: LucideIcons.minus,
            onPressed: onDecrease,
          ),
          const SizedBox(width: QurafySpacing.space2),
          _StepButton(
            key: increaseKey,
            icon: LucideIcons.plus,
            onPressed: onIncrease,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _StepButton({super.key, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;

    return SizedBox(
      width: 44.0,
      height: 44.0,
      child: IconButton(
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          shape: const CircleBorder(),
          side: BorderSide(color: colors.ink.withValues(alpha: 0.22)),
        ),
        icon: Icon(
          icon,
          size: 18.0,
          color: enabled ? colors.ink : colors.muted.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

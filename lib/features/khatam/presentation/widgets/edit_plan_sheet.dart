import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../../quran/domain/entities/position.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../utils/plan_formatters.dart';

/// Bottom sheet ramping "Ubah target selesai".
///
/// Muatannya cuma satu keputusan — pilih tenggat baru — jadi bentuknya sengaja
/// tipis: judul + satu baris konteks, chips tanggal, satu baris ringkasan, CTA.
/// Tidak ada kartu ringkasan terpisah agar di layar tinggi tidak menyisakan
/// ruang kosong; konteks progres cukup satu baris di bawah judul.
class EditPlanSheet extends StatefulWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;

  const EditPlanSheet({super.key, required this.plan, this.overview});

  @override
  State<EditPlanSheet> createState() => _EditPlanSheetState();
}

class _EditPlanSheetState extends State<EditPlanSheet> {
  late DateTime _startDate;
  late DateTime _targetDate;
  int _targetDays = 30;
  int? _selectedPresetDays = 30;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final today = todayDate();
    _startDate = today;

    final initialTarget = widget.plan.targetDate;
    if (initialTarget.isAfter(today)) {
      _targetDate = DateTime(
        initialTarget.year,
        initialTarget.month,
        initialTarget.day,
      );
      _targetDays = inclusiveDayCount(_startDate, _targetDate);
      _selectedPresetDays = planDurationPresets.contains(_targetDays)
          ? _targetDays
          : null;
    } else {
      _targetDays = 30;
      _selectedPresetDays = 30;
      _targetDate = targetDateForDays(_startDate, 30);
    }
  }

  void _onPresetDaysChanged(int days) {
    setState(() {
      _selectedPresetDays = days;
      _targetDays = days;
      _targetDate = targetDateForDays(_startDate, days);
    });
  }

  Future<void> _pickCustomTargetDate() async {
    final today = todayDate();
    final minDate = _startDate.isAfter(today) ? _startDate : today;
    final firstAllowed = minDate.add(const Duration(days: 1));
    final initial = _targetDate.isAfter(firstAllowed)
        ? _targetDate
        : firstAllowed;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstAllowed,
      lastDate: today.add(const Duration(days: 365 * 3)),
    );

    if (picked != null) {
      final days = inclusiveDayCount(_startDate, picked);
      setState(() {
        _targetDate = picked;
        _targetDays = days;
        _selectedPresetDays = planDurationPresets.contains(days) ? days : null;
      });
    }
  }

  String _formatDate(BuildContext context, DateTime date) =>
      formatLocalizedShortDate(context, date);

  void _handleSaveRegenerate() {
    setState(() {
      _isSubmitting = true;
    });

    context.read<KhatamPlanBloc>().add(
      RegenerateKhatamPlanEvent(
        planId: widget.plan.id,
        targetDate: formatIsoDate(_targetDate),
        operation: RegenerateOperation.targetChange,
        language: context.read<LocaleCubit>().state.code,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final completedDays = widget.overview?.completedDays ?? 0;

    final todaySchedule = widget.overview?.todaySchedule;
    final lastReadPos = todaySchedule?.lastReadPosition;

    Position? lastActivePosition = lastReadPos;
    if (lastActivePosition == null &&
        completedDays > 0 &&
        widget.overview?.schedules.isNotEmpty == true) {
      final completedSchedules = widget.overview!.schedules
          .where((s) => s.isCompleted)
          .toList();
      if (completedSchedules.isNotEmpty) {
        lastActivePosition = completedSchedules.last.endPosition;
      }
    }

    final readPages = lastActivePosition?.page ?? 0;
    final totalPages = widget.overview?.totalPages ?? 604;
    final remainingPages = (totalPages - readPages).clamp(0, totalPages);
    final estPagesPerDay = _targetDays > 0
        ? (remainingPages / _targetDays).ceil()
        : remainingPages;

    final progressPct = widget.overview?.progressPercentage.round() ?? 0;
    final contextLine = completedDays > 0
        ? l10n.khatamCompletedDaysProgress(completedDays, progressPct)
        : l10n.khatamNoCompletedDays;

    return BlocListener<KhatamPlanBloc, KhatamPlanState>(
      listener: (context, state) {
        if (state is KhatamPlanLoading) {
          if (_isSubmitting) {
            QfLoadingDialog.show(context);
          }
        } else if (state is KhatamPlanLoaded || state is KhatamPlanEmpty) {
          if (_isSubmitting) {
            _isSubmitting = false;
            QfLoadingDialog.hide(context);
            Navigator.of(context).pop();
          }
        } else if (state is KhatamPlanError) {
          if (_isSubmitting) {
            _isSubmitting = false;
            QfLoadingDialog.hide(context);
            QfSnackBar.error(context, state.message);
          }
        }
      },
      child: Material(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.edge,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),

                  Text(
                    l10n.khatamMenuEditTarget,
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 20.0,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    l10n.khatamEditTargetSubtitle,
                    style: typography.body.copyWith(
                      color: colors.muted,
                      fontSize: 13.0,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),

                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.khatamNewDeadlineLabel,
                            style: typography.body.copyWith(
                              color: colors.ink,
                              fontSize: 13.0,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space3),

                          Wrap(
                            spacing: QurafySpacing.space2,
                            runSpacing: QurafySpacing.space2,
                            children: [
                              for (final days in planDurationPresets)
                                QfPill(
                                  label: l10n.khatamDaysCount(days),
                                  isSelected: _selectedPresetDays == days,
                                  onTap: () => _onPresetDaysChanged(days),
                                ),
                              QfPill(
                                label: _selectedPresetDays == null
                                    ? _formatDate(context, _targetDate)
                                    : l10n.khatamPickDate,
                                leading: Icon(
                                  LucideIcons.calendar,
                                  size: 13.5,
                                  color: colors.muted,
                                ),
                                maxWidth: 160.0,
                                isSelected: _selectedPresetDays == null,
                                onTap: _pickCustomTargetDate,
                              ),
                            ],
                          ),
                          const SizedBox(height: QurafySpacing.space5),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: QurafySpacing.space4,
                              vertical: QurafySpacing.space3,
                            ),
                            decoration: BoxDecoration(
                              color: colors.edgeSoft,
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            child: Column(
                              children: [
                                _SummaryRow(
                                  label: l10n.khatamStatProgress,
                                  value: contextLine,
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                _SummaryRow(
                                  label: l10n.khatamDailyTargetLabel,
                                  value: l10n.khatamApproxPagesPerDay(
                                    estPagesPerDay,
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                _SummaryRow(
                                  label: l10n.khatamFinishLabel,
                                  value: _formatDate(context, _targetDate),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space5),
                        ],
                      ),
                    ),
                  ),

                  QfButton(
                    onPressed: _isSubmitting ? null : _handleSaveRegenerate,
                    variant: QfButtonVariant.dark,
                    size: QfButtonSize.lg,
                    label: l10n.khatamSaveAndRegenerateCta,
                    expand: true,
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

/// Baris ringkasan label–nilai (label muted kiri, nilai tegas kanan) — pola
/// yang sama dengan `_ConfirmRow` di form Khatam Bareng.
class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
            ),
          ),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

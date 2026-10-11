import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/reading_position.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../utils/plan_formatters.dart';

enum RecoveryOption { relaxedAdjust, keepTarget, customDate }

class RecoveryPlanSheet extends StatefulWidget {
  final KhatamPlan plan;
  final KhatamOverview? overview;

  const RecoveryPlanSheet({super.key, required this.plan, this.overview});

  static Future<void> show(
    BuildContext context, {
    required KhatamPlan plan,
    KhatamOverview? overview,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        // Sheet ini selalu dibuka dari layar di bawah shell (halaman plan,
        // kartu jadwal, banner terlewat) yang menyediakan [KhatamPlanBloc],
        // jadi tak perlu cadangan `getIt` — cadangan begitu justru membuat
        // instance lepas yang langganannya menumpuk.
        return BlocProvider.value(
          value: context.read<KhatamPlanBloc>(),
          child: RecoveryPlanSheet(plan: plan, overview: overview),
        );
      },
    );
  }

  @override
  State<RecoveryPlanSheet> createState() => _RecoveryPlanSheetState();
}

class _RecoveryPlanSheetState extends State<RecoveryPlanSheet> {
  late DateTime _startDate;
  late DateTime _originalTargetDate;
  late DateTime _selectedTargetDate;
  late int _missedDays;
  RecoveryOption _selectedOption = RecoveryOption.relaxedAdjust;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _startDate = today;

    _originalTargetDate = DateTime(
      widget.plan.targetDate.year,
      widget.plan.targetDate.month,
      widget.plan.targetDate.day,
    );

    _missedDays =
        widget.overview?.missedDaysCount ?? widget.overview?.missedDays ?? 1;
    if (_missedDays <= 0) _missedDays = 1;

    // Default: Relaxed (undurkan target date sejumlah hari missed)
    final extendedDate = _originalTargetDate.isAfter(_startDate)
        ? _originalTargetDate.add(Duration(days: _missedDays))
        : _startDate.add(const Duration(days: 30));

    _selectedTargetDate = extendedDate;
  }

  void _onOptionSelected(RecoveryOption option) {
    setState(() {
      _selectedOption = option;
      if (option == RecoveryOption.relaxedAdjust) {
        _selectedTargetDate = _originalTargetDate.isAfter(_startDate)
            ? _originalTargetDate.add(Duration(days: _missedDays))
            : _startDate.add(const Duration(days: 30));
      } else if (option == RecoveryOption.keepTarget) {
        final firstAllowed = _startDate.add(const Duration(days: 1));
        _selectedTargetDate = _originalTargetDate.isAfter(firstAllowed)
            ? _originalTargetDate
            : firstAllowed;
      }
    });
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final minDate = _startDate.isAfter(today) ? _startDate : today;
    final firstAllowed = minDate.add(const Duration(days: 1));
    final initial = _selectedTargetDate.isAfter(firstAllowed)
        ? _selectedTargetDate
        : firstAllowed;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstAllowed,
      lastDate: today.add(const Duration(days: 365 * 3)),
    );

    if (picked != null) {
      setState(() {
        _selectedOption = RecoveryOption.customDate;
        _selectedTargetDate = picked;
      });
    }
  }

  String _formatDate(DateTime date) => formatShortDate(date);

  void _handleConfirm() {
    setState(() {
      _isSubmitting = true;
    });

    final targetDateStr =
        '${_selectedTargetDate.year}-${_selectedTargetDate.month.toString().padLeft(2, '0')}-${_selectedTargetDate.day.toString().padLeft(2, '0')}';

    context.read<KhatamPlanBloc>().add(
      RegenerateKhatamPlanEvent(
        planId: widget.plan.id,
        targetDate: targetDateStr,
        operation: RegenerateOperation.smartRecovery,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final remainingDays = _selectedTargetDate.difference(_startDate).inDays + 1;
    final validRemainingDays = remainingDays > 0 ? remainingDays : 1;

    // Calculate last position
    final todaySchedule = widget.overview?.todaySchedule;
    ReadingPosition? lastActivePosition = todaySchedule?.lastReadPosition;
    if (lastActivePosition == null &&
        (widget.overview?.completedDays ?? 0) > 0 &&
        widget.overview?.schedules.isNotEmpty == true) {
      final completed = widget.overview!.schedules
          .where((s) => s.isCompleted)
          .toList();
      if (completed.isNotEmpty) {
        lastActivePosition = completed.last.endPosition;
      }
    }

    final readPages = lastActivePosition?.page ?? 0;
    const totalPages = 604;
    final remainingPages = (totalPages - readPages).clamp(0, totalPages);
    final estPagesPerDay = (remainingPages / validRemainingDays).ceil();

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
            // Konfirmasi keberhasilan muncul sebagai notifikasi lokal dari
            // BLoC, bukan snackbar di sini — sheet ini langsung ditutup.
            Navigator.of(context).pop();
          }
        } else if (state is KhatamPlanError) {
          if (_isSubmitting) {
            _isSubmitting = false;
            QfLoadingDialog.hide(context);
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
          }
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header
              Text(
                'Sesuaikan jadwal khatam',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 19.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ada $_missedDays hari tilawah yang terlewat. Pilih cara '
                'menyesuaikan agar bagian harianmu tetap nyaman dibaca.',
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: QurafySpacing.space6),

              // Option 1: Porsi Tetap Santai (Recommended)
              _buildOptionCard(
                context: context,
                option: RecoveryOption.relaxedAdjust,
                title: 'Tahan bagian harian tetap ringan',
                description:
                    'Target selesai mundur +$_missedDays hari, jadi bacaan '
                    'harianmu tidak menumpuk.',
                badge: 'Disarankan',
                isSelected: _selectedOption == RecoveryOption.relaxedAdjust,
                onTap: () => _onOptionSelected(RecoveryOption.relaxedAdjust),
              ),
              const SizedBox(height: QurafySpacing.space2),

              // Option 2: Target Tetap
              _buildOptionCard(
                context: context,
                option: RecoveryOption.keepTarget,
                title: 'Pertahankan tanggal target',
                description:
                    'Tanggal selesai tidak berubah, bagian bacaan harian '
                    'bertambah untuk mengejar ketertinggalan.',
                isSelected: _selectedOption == RecoveryOption.keepTarget,
                onTap: () => _onOptionSelected(RecoveryOption.keepTarget),
              ),
              const SizedBox(height: QurafySpacing.space2),

              // Option 3: Custom Date
              _buildOptionCard(
                context: context,
                option: RecoveryOption.customDate,
                title: 'Tentukan tanggalnya sendiri',
                description:
                    'Pilih tanggal target khatam sesuai waktu luangmu.',
                isSelected: _selectedOption == RecoveryOption.customDate,
                onTap: _pickCustomDate,
              ),
              const SizedBox(height: QurafySpacing.space6),

              // Summary Preview Box
              QfPlanSurface(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Target selesai baru',
                            style: typography.body.copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13.0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDate(_selectedTargetDate),
                          style: typography.body.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: QurafySpacing.space3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Sisa waktu',
                            style: typography.body.copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13.0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$validRemainingDays hari',
                          style: typography.body.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: QurafySpacing.space3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Estimasi bacaan',
                            style: typography.body.copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13.0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '~$estPagesPerDay halaman / hari',
                          style: typography.body.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),

              // Zero-Guilt Safety Notice
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.shieldCheck, size: 15, color: colors.muted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Riwayat bacaan yang sudah selesai dan catatan hari tilawah tetap aman tersimpan.',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: QfButton(
                      label: 'Batal',
                      variant: QfButtonVariant.secondary,
                      size: QfButtonSize.lg,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: QfButton(
                      label: 'Perbarui jadwal',
                      variant: QfButtonVariant.primary,
                      size: QfButtonSize.lg,
                      onPressed: _handleConfirm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required RecoveryOption option,
    required String title,
    required String description,
    String? badge,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.edgeSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? colors.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 1),
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? colors.accent : Colors.transparent,
                border: Border.all(
                  color: isSelected ? colors.accent : colors.faint,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? Icon(LucideIcons.check, size: 12, color: colors.onAccent)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                            fontSize: 14.0,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: QurafySpacing.space2),
                        Text(
                          badge,
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

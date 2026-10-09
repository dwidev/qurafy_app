import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/reading_position.dart';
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

  String _formatDate(DateTime date) => formatShortDate(date);

  void _handleSaveRegenerate() {
    setState(() {
      _isSubmitting = true;
    });

    context.read<KhatamPlanBloc>().add(
      RegenerateKhatamPlanEvent(
        planId: widget.plan.id,
        targetDate: formatIsoDate(_targetDate),
        operation: RegenerateOperation.targetChange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final completedDays = widget.overview?.completedDays ?? 0;

    final todaySchedule = widget.overview?.todaySchedule;
    final lastReadPos = todaySchedule?.lastReadPosition;

    ReadingPosition? lastActivePosition = lastReadPos;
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

    // Satu baris konteks: seberapa jauh perjalanan sudah berjalan.
    final progressPct = widget.overview?.progressPercentage.round() ?? 0;
    final contextLine = completedDays > 0
        ? 'Hari $completedDays selesai · $progressPct%'
        : 'Belum ada hari yang selesai';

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
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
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
                    'Ubah target selesai',
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 20.0,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    'Pilih tenggat baru. Sisa jadwal harianmu disusun ulang '
                    'mengikuti tanggal ini; bacaan yang sudah selesai tetap utuh.',
                    style: typography.body.copyWith(
                      color: colors.muted,
                      fontSize: 13.0,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),

                  // Isi yang bisa menggulir bila layar pendek — judul di atas
                  // dan CTA di bawah tetap di tempatnya, jadi tak ada overflow
                  // dan tombol selalu terjangkau.
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Label kelompok isian — sama seperti `_FieldLabel` di
                          // form Khatam Bareng, bukan chip hijau bergaya lain.
                          Text(
                            'TENGGAT BARU',
                            style: typography.caption.copyWith(
                              color: colors.faint,
                              fontSize: 11.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space3),

                          // Pilihan tenggat. Terpilih ditandai border gelap +
                          // centang — netral, bukan hijau — agar satu bahasa
                          // dengan form Khatam Bareng.
                          Wrap(
                            spacing: QurafySpacing.space2,
                            runSpacing: QurafySpacing.space2,
                            children: [
                              for (final days in planDurationPresets)
                                _TargetChip(
                                  label: '$days hari',
                                  isSelected: _selectedPresetDays == days,
                                  onTap: () => _onPresetDaysChanged(days),
                                ),
                              _TargetChip(
                                label: _selectedPresetDays == null
                                    ? _formatDate(_targetDate)
                                    : 'Pilih tanggal',
                                icon: LucideIcons.calendar,
                                isSelected: _selectedPresetDays == null,
                                onTap: _pickCustomTargetDate,
                              ),
                            ],
                          ),
                          const SizedBox(height: QurafySpacing.space5),

                          // Ringkasan label–nilai: konsekuensi dari pilihan di
                          // atas. Bentuknya sama seperti `_ConfirmRow` di form
                          // Khatam Bareng.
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
                                  label: 'Progres',
                                  value: contextLine,
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                _SummaryRow(
                                  label: 'Target harian',
                                  value: '≈ $estPagesPerDay halaman',
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                _SummaryRow(
                                  label: 'Selesai',
                                  value: _formatDate(_targetDate),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space5),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(
                    width: double.infinity,
                    child: QfButton(
                      onPressed: _isSubmitting ? null : _handleSaveRegenerate,
                      variant: QfButtonVariant.dark,
                      size: QfButtonSize.lg,
                      label: 'Simpan & susun ulang jadwal',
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

/// Chip durasi/tanggal target — pil lembut, sama seperti form Khatam Bareng.
class _TargetChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TargetChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space3,
          vertical: QurafySpacing.space2,
        ),
        decoration: BoxDecoration(
          // Netral: terpilih = border gelap tipis, bukan blok hijau. Bahasa ini
          // sama dengan `_ModeOption` di form Khatam Bareng.
          color: colors.paper,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(LucideIcons.check, size: 13.5, color: colors.ink),
              const SizedBox(width: 5.0),
            ] else if (icon != null) ...[
              Icon(icon, size: 13.5, color: colors.muted),
              const SizedBox(width: 5.0),
            ],
            // Label boleh panjang (nama tanggal custom) — dibatasi lalu dipotong
            // ellipsis agar tidak meluber di layar sempit.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160.0),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.ink,
                  fontSize: 12.0,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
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
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

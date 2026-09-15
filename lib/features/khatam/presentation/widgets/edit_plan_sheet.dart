import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/data/quran_data.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_destructive_button.dart';
import 'package:qurafy_app/core/widgets/qf_loading_dialog.dart';
import 'package:qurafy_app/core/widgets/qf_native_confirm_dialog.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agt',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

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

  bool _isCanceling = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _startDate = today;
    final initialTarget = widget.plan.targetDate;
    if (initialTarget.isAfter(today)) {
      _targetDate = DateTime(
        initialTarget.year,
        initialTarget.month,
        initialTarget.day,
      );
      _targetDays = _targetDate.difference(_startDate).inDays + 1;
      if ([30, 60, 90, 180].contains(_targetDays)) {
        _selectedPresetDays = _targetDays;
      } else {
        _selectedPresetDays = null;
      }
    } else {
      _targetDays = 30;
      _selectedPresetDays = 30;
      _targetDate = _startDate.add(const Duration(days: 29));
    }
  }

  void _onPresetDaysChanged(int days) {
    setState(() {
      _selectedPresetDays = days;
      _targetDays = days;
      _targetDate = _startDate.add(Duration(days: days - 1));
    });
  }

  Future<void> _pickCustomTargetDate() async {
    final now = DateTime.now();
    final firstAllowed = _startDate.add(const Duration(days: 1));
    final initial = _targetDate.isAfter(firstAllowed)
        ? _targetDate
        : firstAllowed;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstAllowed,
      lastDate: now.add(const Duration(days: 365 * 3)),
    );

    if (picked != null) {
      final days = picked.difference(_startDate).inDays + 1;
      setState(() {
        _targetDate = picked;
        _targetDays = days;
        if ([30, 60, 90, 180].contains(days)) {
          _selectedPresetDays = days;
        } else {
          _selectedPresetDays = null;
        }
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_monthNames[date.month - 1]} ${date.year}';
  }

  Future<void> _handleSaveRegenerate() async {
    setState(() {
      _isSubmitting = true;
    });

    final targetDateStr =
        '${_targetDate.year}-${_targetDate.month.toString().padLeft(2, '0')}-${_targetDate.day.toString().padLeft(2, '0')}';

    context.read<KhatamPlanBloc>().add(
      RegenerateKhatamPlanEvent(
        planId: widget.plan.id,
        targetDate: targetDateStr,
      ),
    );
  }

  Future<void> _handleCancelPlan() async {
    final confirm = await QfNativeConfirmDialog.show(
      context: context,
      title: 'Batalkan Target Khatam?',
      message: 'Apakah Anda yakin ingin membatalkan rencana khatam ini? Riwayat bacaan yang sudah tercatat akan tetap tersimpan.',
      confirmLabel: 'Ya, Batalkan',
      cancelLabel: 'Kembali',
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      setState(() {
        _isCanceling = true;
      });
      context.read<KhatamPlanBloc>().add(CancelKhatamPlanEvent(widget.plan.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final completedDays = widget.overview?.completedDays ?? 0;
    final totalDays = widget.overview?.totalDays ?? 30;
    final currentDay = widget.overview?.currentDay ?? 1;
    final readPages = widget.overview?.readPages ?? 0;
    final totalPages = widget.overview?.totalPages ?? 604;
    final remainingPages = (totalPages - readPages).clamp(0, totalPages);
    final estPagesPerDay = _targetDays > 0
        ? (remainingPages / _targetDays).ceil()
        : remainingPages;

    final todaySchedule = widget.overview?.todaySchedule;
    final lastReadPos = todaySchedule?.lastReadPosition;

    String? lastPositionText;
    if (lastReadPos != null) {
      final surah =
          lastReadPos.surahName ??
          (lastReadPos.surah != null &&
                  lastReadPos.surah! >= 1 &&
                  lastReadPos.surah! <= 114
              ? quranSurahs[lastReadPos.surah! - 1].name
              : 'Surah ${lastReadPos.surah ?? 1}');
      lastPositionText = '$surah ayat ${lastReadPos.verse ?? 1}';
    } else if (completedDays > 0 &&
        widget.overview?.schedules.isNotEmpty == true) {
      // Fallback jika schedule completed: ambil endPosition dari schedule selesai terakhir
      final completedSchedules = widget.overview!.schedules
          .where((s) => s.isCompleted)
          .toList();
      if (completedSchedules.isNotEmpty) {
        final lastCompleted = completedSchedules.last;
        final endPos = lastCompleted.endPosition;
        final surah =
            endPos.surahName ??
            (endPos.surah != null && endPos.surah! >= 1 && endPos.surah! <= 114
                ? quranSurahs[endPos.surah! - 1].name
                : 'Surah ${endPos.surah ?? 1}');
        lastPositionText = '$surah ayat ${endPos.verse ?? 1}';
      }
    }

    final progressText = completedDays > 0
        ? '$completedDays hari selesai'
        : 'Hari ke-$currentDay';

    return BlocListener<KhatamPlanBloc, KhatamPlanState>(
      listener: (context, state) {
        if (state is KhatamPlanLoading) {
          if (_isSubmitting || _isCanceling) {
            QfLoadingDialog.show(context);
          }
        } else if (state is KhatamPlanLoaded || state is KhatamPlanEmpty) {
          if (_isSubmitting || _isCanceling) {
            _isSubmitting = false;
            _isCanceling = false;
            QfLoadingDialog.hide(context);
            Navigator.of(context).pop();
          }
        } else if (state is KhatamPlanError) {
          if (_isSubmitting || _isCanceling) {
            _isSubmitting = false;
            _isCanceling = false;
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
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
              const SizedBox(height: 16),

              // Title & Close Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atur Ulang Target Khatam',
                          style: typography.heading.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 18.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.plan.name,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(LucideIcons.x, color: colors.ink, size: 16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Status Target Saat Ini Card (Modern Gradient Card)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const [Color(0xFF26292E), Color(0xFF141517)]
                        : const [Color(0xFF2A2D33), Color(0xFF111315)],
                  ),
                  border: Border.all(
                    color: isDark
                        ? colors.edge.withValues(alpha: 0.7)
                        : Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'STATUS TARGET SAAT INI',
                          style: typography.caption.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 10.5,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: colors.accent.withValues(alpha: 0.4),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            progressText,
                            style: typography.caption.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PROGRESS BACA',
                                style: typography.caption.copyWith(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$completedDays/$totalDays hari',
                                style: typography.body.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 32,
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'BACAAN TERAKHIR',
                                  style: typography.caption.copyWith(
                                    color: Colors.white.withValues(alpha: 0.5),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  lastPositionText ?? 'Awal Mushaf',
                                  style: typography.body.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colors.accent,
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        lastPositionText != null
                            ? 'Susun ulang jadwal akan menghitung sisa halaman mulai dari $lastPositionText. Riwayat target yang sudah selesai tetap aman.'
                            : 'Sisa jadwal harian akan dikalkulasi ulang menyesuaikan target tanggal selesai yang baru.',
                        style: typography.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          height: 1.4,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Section Label: Target Waktu Baru
              Text(
                'TARGET WAKTU BARU',
                style: typography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  fontSize: 11,
                  color: colors.faint,
                ),
              ),
              const SizedBox(height: 10),

              // Duration Preset Chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildPresetChip(30, '30 Hari', colors, typography),
                  _buildPresetChip(60, '60 Hari', colors, typography),
                  _buildPresetChip(90, '90 Hari', colors, typography),
                  _buildPresetChip(180, '180 Hari', colors, typography),
                  _buildCustomChip(colors, typography),
                ],
              ),
              const SizedBox(height: 16),

              // Target Summary Card (Clean & Warm)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ESTIMASI SELESAI',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatDate(_targetDate),
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 36, color: colors.edgeSoft),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TARGET HARIAN',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '~$estPagesPerDay hal / hari',
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.accent,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons: Modern Primary + Destructive
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting || _isCanceling
                      ? null
                      : _handleSaveRegenerate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.ink,
                    foregroundColor: colors.paper,
                    disabledBackgroundColor: colors.edgeSoft,
                    disabledForegroundColor: colors.faint,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colors.paper,
                            ),
                          ),
                        )
                      : Text(
                          'Simpan & Susun Ulang Jadwal',
                          style: typography.body.copyWith(
                            color: colors.paper,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              QfDestructiveButton(
                label: 'Batalkan Target Khatam',
                icon: LucideIcons.trash2,
                isLoading: _isCanceling,
                onPressed: _isSubmitting || _isCanceling
                    ? null
                    : _handleCancelPlan,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPresetChip(
    int days,
    String label,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    final isSelected = _selectedPresetDays == days;
    return InkWell(
      onTap: () => _onPresetDaysChanged(days),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? colors.ink : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: typography.body.copyWith(
            color: isSelected ? colors.paper : colors.body,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildCustomChip(QurafyColors colors, QurafyTypography typography) {
    final isSelected = _selectedPresetDays == null;
    return InkWell(
      onTap: _pickCustomTargetDate,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? colors.ink : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.calendar,
              size: 14,
              color: isSelected ? colors.paper : colors.muted,
            ),
            const SizedBox(width: 6),
            Text(
              isSelected ? _formatDate(_targetDate) : 'Pilih Tanggal',
              style: typography.body.copyWith(
                color: isSelected ? colors.paper : colors.body,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

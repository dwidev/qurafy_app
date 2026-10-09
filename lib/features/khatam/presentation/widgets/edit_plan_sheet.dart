import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/buttons/qf_destructive_button.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../domain/entities/khatam_overview.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/reading_position.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../utils/plan_formatters.dart';

/// Layar penuh "Sesuaikan rencana" — ubah target selesai & susun ulang jadwal.
///
/// Presentasinya mengikuti bahasa form Khatam Bareng: `AppBar` ringkas dengan
/// judul + satu kalimat pengantar, isi terbagi ke kartu-kartu putih bertajuk,
/// lalu catatan kaki tenang dan satu aksi utama gelap. Ringkasan progres tidak
/// lagi kotak gelap terpisah — cukup satu kartu yang sama, agar seluruh layar
/// terasa satu keluarga.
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

  static const List<int> _presets = [30, 60, 90, 180];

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
      if (_presets.contains(_targetDays)) {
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
    final today = DateTime(now.year, now.month, now.day);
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
      final days = picked.difference(_startDate).inDays + 1;
      setState(() {
        _targetDate = picked;
        _targetDays = days;
        if (_presets.contains(days)) {
          _selectedPresetDays = days;
        } else {
          _selectedPresetDays = null;
        }
      });
    }
  }

  String _formatDate(DateTime date) => formatShortDate(date);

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
        operation: RegenerateOperation.targetChange,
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

    final completedDays = widget.overview?.completedDays ?? 0;
    final totalDays = widget.overview?.totalDays ?? 30;
    final currentDay = widget.overview?.currentDay ?? 1;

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

    String? lastPositionText;
    if (lastActivePosition != null) {
      final surah = lastActivePosition.surahNameId;
      lastPositionText = '$surah ayat ${lastActivePosition.verse}';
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
      child: Scaffold(
        backgroundColor: colors.paper,
        appBar: AppBar(
          backgroundColor: colors.paper,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          // Judul dua baris: nama aksi + satu kalimat pengantar.
          toolbarHeight: 64.0,
          leading: IconButton(
            icon: Icon(LucideIcons.chevronLeft, color: colors.ink, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ubah target selesai',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 18.0,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                'Pilih tenggat baru, sisa jadwal disusun ulang',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              20,
              QurafySpacing.space3,
              20,
              QurafySpacing.space8,
            ),
            children: [
              // ── Kartu 1: kondisi saat ini ──────────────────────────────
              _FormCard(
                title: 'Kondisi saat ini',
                children: [
                  _StatRow(label: 'Progres', value: progressText),
                  const SizedBox(height: QurafySpacing.space3),
                  _StatRow(
                    label: 'Tuntas',
                    value: '$completedDays dari $totalDays hari',
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  _StatRow(
                    label: 'Bacaan terakhir',
                    value: lastPositionText ?? 'Belum mulai',
                    emphasize: lastPositionText != null,
                  ),
                ],
              ),

              const SizedBox(height: QurafySpacing.space4),

              // ── Kartu 2: target baru ───────────────────────────────────
              _FormCard(
                title: 'Target selesai baru',
                children: [
                  Wrap(
                    spacing: QurafySpacing.space2,
                    runSpacing: QurafySpacing.space2,
                    children: [
                      for (final days in _presets)
                        _PresetChip(
                          label: '$days hari',
                          isSelected: _selectedPresetDays == days,
                          onTap: () => _onPresetDaysChanged(days),
                        ),
                      _PresetChip(
                        label: _selectedPresetDays == null
                            ? _formatDate(_targetDate)
                            : 'Pilih tanggal',
                        icon: LucideIcons.calendar,
                        isSelected: _selectedPresetDays == null,
                        onTap: _pickCustomTargetDate,
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space3,
                      vertical: 12.0,
                    ),
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Column(
                      children: [
                        _StatRow(
                          label: 'Estimasi selesai',
                          value: _formatDate(_targetDate),
                          emphasize: true,
                        ),
                        const SizedBox(height: QurafySpacing.space2),
                        _StatRow(
                          label: 'Target harian',
                          value: '~$estPagesPerDay hal / hari',
                          emphasize: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: QurafySpacing.space5),

              // Catatan kaki: apa yang berubah di sisi sistem saat jadwal
              // disusun ulang. Bukan keputusan pengguna — cukup tenang di kaki.
              Text(
                'Yang terjadi saat disusun ulang',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              _Footnote(
                icon: LucideIcons.calendarClock,
                text: lastPositionText != null
                    ? 'Sisa halaman dihitung ulang mulai dari $lastPositionText'
                    : 'Sisa halaman dihitung ulang mengikuti tanggal baru',
              ),
              const SizedBox(height: QurafySpacing.space2),
              _Footnote(
                icon: LucideIcons.shieldCheck,
                text: 'Riwayat bacaan yang sudah selesai tetap aman',
              ),

              const SizedBox(height: QurafySpacing.space6),

              SizedBox(
                width: double.infinity,
                child: QfButton(
                  onPressed: _isSubmitting || _isCanceling
                      ? null
                      : _handleSaveRegenerate,
                  variant: QfButtonVariant.dark,
                  size: QfButtonSize.lg,
                  label: 'Simpan & susun ulang jadwal',
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              QfDestructiveButton(
                label: 'Batalkan target khatam',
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
}

/// Kartu putih lembut yang membungkus satu kelompok isian — salinan bahasa
/// visual form Khatam Bareng agar kedua permukaan terasa satu keluarga.
class _FormCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _FormCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          ...children,
        ],
      ),
    );
  }
}

/// Baris label–nilai tenang, dipakai di dalam kartu.
class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  /// Nilai diberi bobot lebih tegas (mis. angka yang baru saja berubah).
  final bool emphasize;

  const _StatRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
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
              color: emphasize ? colors.ink : colors.body,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
  }
}

/// Chip durasi/tanggal target — gaya pil yang sama seperti form Khatam Bareng.
class _PresetChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _PresetChip({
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
          color: isSelected ? colors.accentSoft : colors.paper,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(
            color: isSelected
                ? colors.accent.withValues(alpha: 0.5)
                : colors.edge,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13.5,
                color: isSelected ? colors.accent : colors.muted,
              ),
              const SizedBox(width: QurafySpacing.space2),
            ],
            Text(
              label,
              style: typography.caption.copyWith(
                color: isSelected ? colors.accent : colors.body,
                fontSize: 12.0,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris catatan kaki bertitik ikon — senada catatan kaki layar "Jeda rencana".
class _Footnote extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Footnote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14.0, color: colors.faint),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            text,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../features/subscription/domain/entities/entitlement.dart';
import '../../../../features/subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../../features/subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/pause_reason.dart';
import '../../domain/usecases/pause_plan_use_case.dart';
import '../../domain/utils/plan_pause_calculator.dart';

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

/// Ikon per alasan. Kode dan labelnya milik domain — di sini hanya bentuk
/// visualnya.
const Map<PauseReason, IconData> _reasonIcons = {
  PauseReason.sick: LucideIcons.heartPulse,
  PauseReason.travel: LucideIcons.plane,
  PauseReason.work: LucideIcons.briefcase,
  PauseReason.menstruation: LucideIcons.moon,
  PauseReason.family: LucideIcons.users,
  PauseReason.rest: LucideIcons.batteryLow,
  PauseReason.other: LucideIcons.pencil,
};

/// Alasan yang ditawarkan sebagai chip, berurutan. Nifas diterima server tetapi
/// belum punya chip sendiri.
const List<PauseReason> _selectableReasons = [
  PauseReason.sick,
  PauseReason.travel,
  PauseReason.work,
  PauseReason.menstruation,
  PauseReason.family,
  PauseReason.rest,
  PauseReason.other,
];

/// Dipanggil saat pengguna menekan "Jeda sekarang". [reason] dan [reasonNote]
/// bernilai `null` bila alasan dilewati.
typedef PauseConfirmCallback = void Function(
  DateTime endDate,
  PauseReason? reason,
  String? reasonNote,
);

/// Bottom sheet "Jeda rencana" / "Perpanjang jeda".
///
/// Jeda bukan status rencana — hanya rentang tanggal yang membekukan rentetan
/// harian. Karena itu sheet ini tidak menawarkan apa pun yang menghapus bacaan,
/// dan copy-nya sengaja tidak menyalahkan pengguna.
class PausePlanSheet extends StatefulWidget {
  final KhatamPlan plan;
  final int usedPauseCount;
  final int recordedShiftDays;
  final bool isExtension;
  final bool isPro;

  /// Batas produk dari `/me/entitlements` → `limits` (§9.1.1). Angka di sini
  /// **bukan** salinan lokal, melainkan nilai yang ditegakkan server; `0`
  /// berarti tanpa batas.
  final EntitlementLimits limits;

  /// Jadwal hari ini sudah selesai? Jeda mulai besok kalau begitu, sehingga
  /// batas atas tanggalnya ikut bergeser satu hari.
  final bool isTodayScheduleCompleted;

  final PauseConfirmCallback onConfirm;

  const PausePlanSheet({
    super.key,
    required this.plan,
    required this.onConfirm,
    this.usedPauseCount = 0,
    this.recordedShiftDays = 0,
    this.isExtension = false,
    this.isTodayScheduleCompleted = false,
    this.isPro = false,
    this.limits = EntitlementLimits.free,
  });

  static Future<void> show(
    BuildContext context, {
    required KhatamPlan plan,
    required PauseConfirmCallback onConfirm,
    int usedPauseCount = 0,
    int recordedShiftDays = 0,
    bool isExtension = false,
    bool isTodayScheduleCompleted = false,
  }) {
    final ctx = context;
    bool isPro = false;
    var limits = EntitlementLimits.free;
    try {
      final st = ctx.read<EntitlementCubit>().state;
      final entitlement = switch (st) {
        EntitlementLoaded(entitlement: final e) => e,
        EntitlementError(fallback: final f) => f,
        _ => null,
      };
      if (entitlement != null) {
        isPro = entitlement.hasFeature(FeatureKeys.unlimitedPause);
        limits = entitlement.limits;
      }
    } catch (_) {}
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PausePlanSheet(
        plan: plan,
        onConfirm: onConfirm,
        usedPauseCount: usedPauseCount,
        recordedShiftDays: recordedShiftDays,
        isExtension: isExtension,
        isTodayScheduleCompleted: isTodayScheduleCompleted,
        isPro: isPro,
        limits: limits,
      ),
    );
  }

  @override
  State<PausePlanSheet> createState() => _PausePlanSheetState();
}

class _PausePlanSheetState extends State<PausePlanSheet> {
  late DateTime _pauseStartDate;
  late DateTime _endDate;
  final TextEditingController _reasonController = TextEditingController();
  PauseReason? _selectedReason;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  /// Batas panjang satu jeda efektif. Pro (atau `0` dari server) = tanpa batas.
  int get _maxDaysPerPause => widget.isPro ? 0 : widget.limits.maxDaysPerPause;

  /// Batas jumlah jeda efektif. Pro (atau `0` dari server) = tanpa batas.
  int get _maxPausesPerPlan =>
      widget.isPro ? 0 : widget.limits.maxPausesPerPlan;

  /// Batas total pergeseran target efektif. Pro (atau `0`) = tanpa batas.
  int get _maxTotalShiftDays =>
      widget.isPro ? 0 : widget.limits.maxTotalShiftDays;

  /// Batas atas tanggal jeda. Pro menahan sampai **tanggal target** rencana,
  /// bukan sekadar beberapa hari: menjeda melewati target tidak masuk akal.
  ///
  /// Kalau target sudah lewat/dekat, batasnya dijepit agar tak pernah mendahului
  /// hari mulai — `showDatePicker` menolak `lastDate < firstDate`.
  DateTime get _lastAllowedEndDate {
    final target = PlanPauseCalculator.dateOnly(widget.plan.targetDate);
    if (_maxDaysPerPause == 0) {
      // Tanpa batas panjang: jepit ke tanggal target agar tetap masuk akal.
      return target.isBefore(_pauseStartDate) ? _pauseStartDate : target;
    }

    final free = _pauseStartDate.add(Duration(days: _maxDaysPerPause - 1));
    // Jangan izinkan melewati tanggal target walau batas paket lebih longgar.
    if (target.isBefore(free)) {
      return target.isBefore(_pauseStartDate) ? _pauseStartDate : target;
    }
    return free;
  }

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    final today = PlanPauseCalculator.dateOnly(now);
    _pauseStartDate = widget.isTodayScheduleCompleted
        ? today.add(const Duration(days: 1))
        : today;

    // Free default 3 hari; Pro default 3 hari juga (awal yang tenang), tetapi
    // pengguna Pro bebas memanjangkan sampai tanggal target. Dijepit ke batas
    // atas kalau targetnya lebih pendek.
    final defaultEnd = _pauseStartDate.add(const Duration(days: 2));
    final lastAllowed = _lastAllowedEndDate;
    _endDate = defaultEnd.isAfter(lastAllowed) ? lastAllowed : defaultEnd;
  }

  int get _pauseLength => PlanPauseCalculator.pauseLengthInDays(
    startDate: _pauseStartDate,
    endDate: _endDate,
  );

  /// Sisa kuota jeda. Tak terbatas (`0`) dipetakan ke angka besar supaya
  /// perhitungan "masih ada sisa" tetap sederhana.
  int get _remainingPauses => _maxPausesPerPlan == 0
      ? 1 << 30
      : (_maxPausesPerPlan - widget.usedPauseCount).clamp(0, 99);

  bool get _hasQuotaLeft => _remainingPauses > 0;

  /// Total pergeseran target setelah jeda ini ikut dihitung, bukan hanya
  /// panjang jeda yang sedang dipilih.
  int get _totalShiftDays => widget.recordedShiftDays + _pauseLength;

  bool get _exceedsTotalShift =>
      _maxTotalShiftDays != 0 && _totalShiftDays > _maxTotalShiftDays;

  bool get _canSubmit => _hasQuotaLeft && !_exceedsTotalShift;

  DateTime get _projectedTargetDate => PlanPauseCalculator.projectedTargetDate(
    targetDate: widget.plan.targetDate,
    totalShiftDays: widget.recordedShiftDays + _pauseLength,
  );

  Future<void> _pickEndDate() async {
    final lastAllowed = _lastAllowedEndDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isAfter(lastAllowed) ? lastAllowed : _endDate,
      firstDate: _pauseStartDate,
      lastDate: lastAllowed,
    );

    if (picked != null) {
      setState(() => _endDate = PlanPauseCalculator.dateOnly(picked));
    }
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

  String _formatShortDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]}';

  /// Catatan hanya bermakna untuk pilihan bebas teks; untuk pilihan lain yang
  /// dikirim cukup kodenya.
  String? get _reasonNote {
    if (_selectedReason != PauseReason.other) return null;

    final note = _reasonController.text.trim();
    return note.isEmpty ? null : note;
  }

  void _handleConfirm() {
    widget.onConfirm(_endDate, _selectedReason, _reasonNote);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final title = widget.isExtension ? 'Perpanjang jeda' : 'Jeda rencana';
    final subtitle = widget.isExtension
        ? 'Tambahan hari istirahat'
        : 'Berhenti sebentar, bukan berhenti';

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              _buildHeader(context, title: title, subtitle: subtitle),
              const SizedBox(height: QurafySpacing.space4),

              _buildDateField(context),
              const SizedBox(height: QurafySpacing.space4),

              _buildReasonSection(context),
              const SizedBox(height: QurafySpacing.space4),

              _buildEffectsCard(context),
              const SizedBox(height: QurafySpacing.space3),

              _buildQuotaLine(context),

              if (!widget.isPro && _exceedsTotalShift) ...[
                const SizedBox(height: QurafySpacing.space3),
                _buildQuotaNote(
                  context,
                  'Total pergeseran target paket Gratis maksimal '
                  '$_maxTotalShiftDays hari. Pilih tanggal jeda '
                  'yang lebih pendek.',
                ),
              ] else if (!widget.isPro && !_hasQuotaLeft) ...[
                const SizedBox(height: QurafySpacing.space3),
                _buildQuotaNote(
                  context,
                  'Jeda pada paket Gratis maksimal '
                  '$_maxDaysPerPause hari dan '
                  '$_maxPausesPerPlan kali per rencana. '
                  'Kuotamu sudah terpakai.',
                ),
              ],

              const SizedBox(height: QurafySpacing.space6),

              Row(
                children: [
                  Expanded(
                    child: QfButton(
                      onPressed: () => Navigator.of(context).pop(),
                      variant: QfButtonVariant.secondary,
                      size: QfButtonSize.lg,
                      label: 'Batal',
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: QfButton(
                      onPressed: _canSubmit ? _handleConfirm : null,
                      variant: QfButtonVariant.primary,
                      size: QfButtonSize.lg,
                      label: widget.isExtension
                          ? 'Perpanjang'
                          : 'Jeda sekarang',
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

  Widget _buildHeader(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(LucideIcons.circlePause, color: colors.accent, size: 20),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 18.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sampai kapan?',
          style: typography.label.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 14.0,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        InkWell(
          onTap: _pickEndDate,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.edge, width: 1),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    LucideIcons.calendarClock,
                    size: 17,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatDate(_endDate),
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 15.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatShortDate(_pauseStartDate)} → '
                        '${_formatShortDate(_endDate)} · $_pauseLength hari',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronDown, size: 18, color: colors.faint),
              ],
            ),
          ),
        ),
        if (!widget.isPro) ...[
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Paket Gratis maksimal $_maxDaysPerPause hari per jeda.',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReasonSection(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isCustomSelected = _selectedReason == PauseReason.other;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Alasan menjeda',
              style: typography.label.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 14.0,
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              'opsional',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        Wrap(
          spacing: QurafySpacing.space2,
          runSpacing: QurafySpacing.space2,
          children: _selectableReasons
              .map((reason) => _buildReasonChip(context, reason: reason))
              .toList(),
        ),
        if (isCustomSelected) ...[
          const SizedBox(height: QurafySpacing.space3),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            minLines: 2,
            maxLength: maxPauseReasonNoteLength,
            textCapitalization: TextCapitalization.sentences,
            style: typography.body.copyWith(color: colors.ink, fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Tulis alasannya di sini…',
              hintStyle: typography.body.copyWith(
                color: colors.faint,
                fontSize: 13.5,
              ),
              counterStyle: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.0,
              ),
              filled: true,
              fillColor: colors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: QurafySpacing.space3,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colors.edge, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colors.edge, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: colors.accent.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReasonChip(BuildContext context, {required PauseReason reason}) {
    final colors = context.colors;
    final typography = context.typography;
    final isSelected = _selectedReason == reason;

    return InkWell(
      onTap: () {
        setState(() {
          // Menekan pilihan yang sama membatalkan alasan: semuanya opsional,
          // jadi harus ada jalan kembali ke "tanpa alasan".
          _selectedReason = isSelected ? null : reason;
        });
      },
      borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      child: AnimatedContainer(
        duration: QurafyTheme.motionFast,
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
            Icon(
              _reasonIcons[reason] ?? LucideIcons.circleHelp,
              size: 13.5,
              color: isSelected ? colors.accent : colors.muted,
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              reason.label,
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

  /// Ringkasan efek jeda sebagai daftar ringkas beraksen.
  ///
  /// Bukan kotak abu berisi dinding teks: tiap baris punya ikon, dan baris
  /// yang benar-benar mengubah sesuatu (target bergeser) diberi aksen hijau
  /// sebagai satu-satunya titik terang. Sisanya tetap tenang.
  Widget _buildEffectsCard(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEffectRow(
            context,
            icon: LucideIcons.hourglass,
            text: 'Rentetan harianmu dibekukan',
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildEffectRow(
            context,
            icon: LucideIcons.bookOpen,
            text: 'Tidak ada bacaan yang hilang',
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildEffectRow(
            context,
            icon: LucideIcons.calendarClock,
            text:
                'Target khatam bergeser jadi '
                '${_formatDate(_projectedTargetDate)}',
            highlight: true,
          ),
          const SizedBox(height: QurafySpacing.space3),
          _buildEffectRow(
            context,
            icon: LucideIcons.bellOff,
            text:
                'Notifikasi dimatikan selama jeda, lalu kami kabari '
                'saat hari jeda berakhir',
          ),
        ],
      ),
    );
  }

  Widget _buildEffectRow(
    BuildContext context, {
    required IconData icon,
    required String text,
    bool highlight = false,
  }) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: highlight ? colors.accent : colors.muted),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            text,
            style: typography.body.copyWith(
              color: highlight ? colors.ink : colors.body,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.normal,
              fontSize: 13.0,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuotaLine(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final text = widget.isPro
        ? 'Jeda tanpa batas di paket Pro'
        : 'Sisa jeda di paketmu: $_remainingPauses dari $_maxPausesPerPlan';

    return Row(
      children: [
        Icon(
          widget.isPro ? LucideIcons.sparkles : LucideIcons.info,
          size: 14,
          color: widget.isPro ? colors.accent : colors.faint,
        ),
        const SizedBox(width: QurafySpacing.space2),
        Expanded(
          child: Text(
            text,
            style: typography.caption.copyWith(
              color: widget.isPro ? colors.accent : colors.muted,
              fontWeight: widget.isPro ? FontWeight.w600 : FontWeight.normal,
              fontSize: 12.0,
            ),
          ),
        ),
      ],
    );
  }

  /// Kuota habis atau batas pergeseran terlampaui: jelaskan alasannya, jangan
  /// biarkan tombol mati tanpa sebab.
  Widget _buildQuotaNote(BuildContext context, String message) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 12.0,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontSize: 12.0,
          height: 1.4,
        ),
      ),
    );
  }
}

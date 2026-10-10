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

/// Layar penuh "Jeda rencana" / "Perpanjang jeda".
///
/// Jeda bukan status rencana — hanya rentang tanggal yang membekukan rentetan
/// harian. Karena itu layar ini tidak menawarkan apa pun yang menghapus bacaan,
/// dan copy-nya sengaja tidak menyalahkan pengguna.
///
/// Presentasinya satu halaman penuh dengan `AppBar` sungguhan (bukan bottom
/// sheet), mengikuti bahasa form Khatam Bareng: judul + satu kalimat pengantar,
/// lalu isi terbagi ke kartu-kartu putih bertajuk.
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
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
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

  /// Tanggal berakhir paling awal yang masuk akal: **besok** relatif terhadap
  /// hari mulai jeda. Satu jeda selalu memuat minimal satu malam penuh, jadi
  /// "berakhir hari ini" — apalagi rentang kosong — tidak pernah ditawarkan.
  ///
  /// Karena hari mulai sendiri belum tentu hari ini (jeda bisa mulai besok
  /// bila jadwal hari ini sudah tuntas), batasnya dihitung dari hari mulai,
  /// bukan dari jam sekarang.
  DateTime get _pauseStartDatePlusOne =>
      _pauseStartDate.add(const Duration(days: 1));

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

  /// Batas atas yang sudah menghormati "minimal besok".
  ///
  /// Batas bawah selalu menang saat keduanya bentrok: kalau target rencana
  /// sudah lewat atau jatuh besok, `_lastAllowedEndDate` bisa berada di atau
  /// sebelum besok. Membiarkannya begitu akan menghasilkan
  /// `lastDate < firstDate` dan `showDatePicker` menolaknya, jadi batas atas
  /// dinaikkan ke besok — jeda boleh melewati target lama, dan tanggal target
  /// memang baru digeser server saat resume.
  DateTime get _effectiveLastAllowedEndDate {
    final last = _lastAllowedEndDate;
    return last.isBefore(_pauseStartDatePlusOne)
        ? _pauseStartDatePlusOne
        : last;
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
    final defaultEnd = _pauseStartDatePlusOne.add(const Duration(days: 1));
    final lastAllowed = _effectiveLastAllowedEndDate;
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
    // Batas bawah = besok: "berakhir hari ini" (rentang 0–1 hari) tidak pernah
    // ditawarkan. Batas atas tetap menghormati target & kuota paket.
    final firstAllowed = _pauseStartDatePlusOne;
    final lastAllowed = _effectiveLastAllowedEndDate;

    final initial = _endDate.isBefore(firstAllowed)
        ? firstAllowed
        : (_endDate.isAfter(lastAllowed) ? lastAllowed : _endDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstAllowed,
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

  /// Tanggal jatuh hari ini — beri aksen hijau seperti `_DateField` form grup.
  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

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
    final typography = context.typography;

    final title = widget.isExtension ? 'Perpanjang jeda' : 'Jeda rencana';
    final subtitle = widget.isExtension
        ? 'Tambahan hari istirahat untuk rencanamu.'
        : 'Istirahat sejenak. Bacaanmu tetap utuh.';

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 64.0,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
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
              subtitle,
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
            // ── Kartu 1: sampai kapan ────────────────────────────────────
            _FormCard(
              title: 'Sampai kapan?',
              children: [
                _DateField(
                  label: 'Berakhir',
                  value: _formatDate(_endDate),
                  isToday: _isToday(_endDate),
                  onTap: _pickEndDate,
                ),
                const SizedBox(height: QurafySpacing.space3),
                _InfoRow(
                  icon: LucideIcons.calendarRange,
                  text:
                      '${_formatShortDate(_pauseStartDate)} → '
                      '${_formatShortDate(_endDate)} · $_pauseLength hari',
                ),
                if (!widget.isPro) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _InfoRow(
                    icon: LucideIcons.info,
                    text:
                        'Paket Gratis maksimal $_maxDaysPerPause hari '
                        'per jeda.',
                  ),
                ],
              ],
            ),

            const SizedBox(height: QurafySpacing.space4),

            // ── Kartu 2: alasan (opsional) ──────────────────────────────
            _FormCard(
              title: 'Alasan menjeda',
              children: [
                Text(
                  'Opsional',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Wrap(
                  spacing: QurafySpacing.space2,
                  runSpacing: QurafySpacing.space2,
                  children: _selectableReasons
                      .map(
                        (reason) => _buildReasonChip(context, reason: reason),
                      )
                      .toList(),
                ),
                if (_selectedReason == PauseReason.other) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  TextField(
                    controller: _reasonController,
                    maxLines: 3,
                    minLines: 2,
                    maxLength: maxPauseReasonNoteLength,
                    textCapitalization: TextCapitalization.sentences,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontSize: 14.5,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Tulis alasannya di sini…',
                      hintStyle: TextStyle(color: colors.faint, fontSize: 14.5),
                      counterStyle: typography.caption.copyWith(
                        color: colors.faint,
                        fontSize: 11.0,
                      ),
                      filled: true,
                      fillColor: colors.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14.0,
                        vertical: 14.0,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: BorderSide(color: colors.edge, width: 1.0),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: BorderSide(color: colors.ink, width: 1.4),
                      ),
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: QurafySpacing.space5),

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

            const SizedBox(height: QurafySpacing.space5),

            // Catatan kaki: apa yang terjadi di sisi sistem Qurafy saat dijeda.
            // Bukan keputusan yang perlu diambil pengguna, jadi cukup tenang di
            // kaki halaman — bukan kartu setara kartu isian di atas.
            _buildEffectsFootnote(context),

            const SizedBox(height: QurafySpacing.space6),

            // Batal tipis di atas, aksi utama gelap penuh di bawah — sama
            // seperti tombol "Buat grup" di form Khatam Bareng.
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
                  flex: 2,
                  child: QfButton(
                    onPressed: _canSubmit ? _handleConfirm : null,
                    variant: QfButtonVariant.dark,
                    size: QfButtonSize.lg,
                    label: widget.isExtension ? 'Perpanjang' : 'Jeda sekarang',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
            // Label boleh panjang ("Safar & perjalanan"): di dalam kartu yang
            // sempit, `Flexible` + ellipsis menjaga chip tetap di barisnya.
            Flexible(
              child: Text(
                reason.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: isSelected ? colors.accent : colors.body,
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

  /// Catatan kaki "Yang terjadi saat dijeda" — murni info sistem Qurafy, bukan
  /// keputusan yang perlu diambil pengguna. Karena itu tampil tenang di kaki
  /// halaman: satu label kecil, lalu daftar ringkas berikon tanpa kartu dan
  /// tanpa aksen, agar tak berebut perhatian dengan isian di atasnya.
  Widget _buildEffectsFootnote(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final effects = <(IconData, String)>[
      (
        LucideIcons.calendarClock,
        'Target khatam bergeser jadi ${_formatDate(_projectedTargetDate)}',
      ),
      (LucideIcons.hourglass, 'Rentetan harianmu dibekukan'),
      (LucideIcons.bookOpen, 'Tidak ada bacaan yang hilang'),
      (
        LucideIcons.bellOff,
        'Notifikasi dimatikan, lalu kami kabari saat jeda usai',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Yang terjadi saat dijeda',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.0,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        for (var i = 0; i < effects.length; i++) ...[
          if (i > 0) const SizedBox(height: QurafySpacing.space2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(effects[i].$1, size: 14.0, color: colors.faint),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Text(
                  effects[i].$2,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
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
          widget.isPro ? LucideIcons.infinity : LucideIcons.info,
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

/// Kartu putih lembut yang membungkus satu kelompok isian.
///
/// Bahasa visual "clean & modern": permukaan `surface` ber-radius 20, tanpa
/// border keras, dengan bayangan sangat halus agar terangkat tipis dari kertas.
/// Salinan pola yang sama seperti form Khatam Bareng supaya kedua permukaan
/// terasa satu keluarga.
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

/// Kolom tanggal bergaya form Khatam Bareng: label kecil + nilai + pil
/// "Hari ini" saat tanggalnya jatuh hari ini.
class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isToday;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.isToday = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space3,
          vertical: 11.0,
        ),
        decoration: BoxDecoration(
          color: isToday ? colors.accentSoft : colors.paper,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: isToday ? colors.accent.withValues(alpha: 0.5) : colors.edge,
            width: 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.calendar,
                  size: 12.5,
                  color: isToday ? colors.accent : colors.faint,
                ),
                const SizedBox(width: 5.0),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(
                      color: isToday ? colors.accent : colors.faint,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isToday) ...[
                  const SizedBox(width: 5.0),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.0,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent,
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Text(
                      'Hari ini',
                      style: typography.caption.copyWith(
                        color: colors.paper,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 3.0),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris keterangan tenang: ikon kecil + teks.
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.0),
          child: Icon(icon, size: 13.0, color: colors.faint),
        ),
        const SizedBox(width: 6.0),
        Expanded(
          child: Text(
            text,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

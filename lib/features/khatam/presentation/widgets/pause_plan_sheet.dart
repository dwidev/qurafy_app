import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../../../../features/subscription/domain/entities/entitlement.dart';
import '../../../../features/subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../../features/subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/khatam_plan.dart';
import '../../domain/entities/pause_reason.dart';
import '../../domain/usecases/pause_plan_use_case.dart';
import '../../domain/utils/plan_pause_calculator.dart';
import '../utils/plan_formatters.dart';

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

/// Ikon per alasan jeda.
///
/// Teks saja tidak cukup: daftar alasan dibaca sekilas, dan ikon membuat
/// "Sakit" atau "Perjalanan" dikenali sebelum labelnya dibaca.
const Map<PauseReason, IconData> _reasonIcons = {
  PauseReason.sick: LucideIcons.heartPulse,
  PauseReason.travel: LucideIcons.plane,
  PauseReason.work: LucideIcons.briefcase,
  PauseReason.menstruation: LucideIcons.moon,
  PauseReason.family: LucideIcons.users,
  PauseReason.rest: LucideIcons.batteryLow,
  PauseReason.other: LucideIcons.pencil,
};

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
  final bool isTodayCompleted;
  final bool isPro;

  /// Batas produk dari `/me/entitlements` → `limits` (§9.1.1). Angka di sini
  /// **bukan** salinan lokal, melainkan nilai yang ditegakkan server; `0`
  /// berarti tanpa batas.
  final EntitlementLimits limits;

  /// Akhir jeda yang sedang berjalan, hanya relevan saat [isExtension] `true`.
  /// Tanggal ini dan sebelumnya tak boleh dipilih lagi — perpanjangan hanya
  /// boleh maju ke depan dari titik akhir jeda yang sedang berlangsung.
  final DateTime? pausedUntil;

  final PauseConfirmCallback onConfirm;

  const PausePlanSheet({
    super.key,
    required this.plan,
    required this.onConfirm,
    this.usedPauseCount = 0,
    this.recordedShiftDays = 0,
    this.isExtension = false,
    this.isTodayCompleted = false,
    this.pausedUntil,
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
    bool isTodayCompleted = false,
    DateTime? pausedUntil,
  }) {
    final ctx = context;
    bool isPro = false;
    var limits = EntitlementLimits.free;
    try {
      final st = ctx.read<EntitlementCubit>().state;
      final entitlement = st.entitlementOrNull;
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
          isTodayCompleted: isTodayCompleted,
          pausedUntil: pausedUntil,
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
  late DateTime _initialWindowStart;
  late DateTime _windowStart;
  late PageController _pageController;
  int _currentPageIndex = 0;
  final TextEditingController _reasonController = TextEditingController();
  PauseReason? _selectedReason;

  @override
  void dispose() {
    _pageController.dispose();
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
  /// hari mulai — date picker menolak `lastDate < firstDate`.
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

  /// Batas atas yang sudah menghormati titik mulai jeda.
  DateTime get _effectiveLastAllowedEndDate {
    final last = _lastAllowedEndDate;
    return last.isBefore(_pauseStartDate) ? _pauseStartDate : last;
  }

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    final today = PlanPauseCalculator.dateOnly(now);

    final until = widget.isExtension ? widget.pausedUntil : null;
    if (until != null) {
      final baseUntil = PlanPauseCalculator.dateOnly(until);
      _pauseStartDate = baseUntil.isBefore(today)
          ? today
          : baseUntil.add(const Duration(days: 1));
    } else if (widget.isTodayCompleted) {
      _pauseStartDate = today.add(const Duration(days: 1));
    } else {
      _pauseStartDate = today;
    }

    final defaultEnd = _pauseStartDate.add(const Duration(days: 2));
    final lastAllowed = _effectiveLastAllowedEndDate;
    _endDate = defaultEnd.isAfter(lastAllowed) ? lastAllowed : defaultEnd;

    final weekday = (_pauseStartDate.weekday - DateTime.monday) % 7;
    _initialWindowStart = _pauseStartDate.subtract(Duration(days: weekday));
    _windowStart = _initialWindowStart;
    _currentPageIndex = 0;
    _pageController = PageController(initialPage: _currentPageIndex);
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

  void _onDayTapped(DateTime day) {
    final dateOnly = PlanPauseCalculator.dateOnly(day);
    final firstAllowed = _pauseStartDate;
    final lastAllowed = _effectiveLastAllowedEndDate;
    if (dateOnly.isBefore(firstAllowed) || dateOnly.isAfter(lastAllowed)) {
      return;
    }
    setState(() => _endDate = dateOnly);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _windowStartForPage(int page) {
    return _initialWindowStart.add(Duration(days: page * 14));
  }

  int get _maxPageIndex {
    if (!widget.isPro) return 0;
    var maxPage = 0;
    while (true) {
      final nextStart = _windowStartForPage(maxPage + 1);
      if (nextStart.isAfter(_effectiveLastAllowedEndDate)) {
        break;
      }
      maxPage++;
    }
    return maxPage;
  }

  int get _totalPageCount => _maxPageIndex + 1;

  bool get _canGoBack => _currentPageIndex > 0;

  bool get _canGoNext => _currentPageIndex < _maxPageIndex;

  void _goToPreviousWindow() {
    if (!_canGoBack) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _goToNextWindow() {
    if (!_canGoNext) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPageIndex = index;
      _windowStart = _windowStartForPage(index);
    });
  }

  String _windowLabel(BuildContext context) {
    final end = _windowStart.add(const Duration(days: 13));
    if (_windowStart.month == end.month) {
      return formatLocalizedMonthYear(context, _windowStart);
    }
    if (_windowStart.year == end.year) {
      return '${formatLocalizedMonthShort(context, _windowStart)} – '
          '${formatLocalizedMonthYear(context, end)}';
    }
    return '${formatLocalizedMonthYear(context, _windowStart)} – '
        '${formatLocalizedMonthYear(context, end)}';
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
    final l10n = context.l10n;

    final title = widget.isExtension
        ? l10n.khatamPauseExtendCta
        : l10n.khatamPausePlanTitle;
    final subtitle = widget.isExtension
        ? l10n.khatamPausePlanExtendSubtitle
        : l10n.khatamPausePlanSubtitle;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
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
                fontWeight: FontWeight.w500,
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
            // ── Kartu 1: kalender rentang jeda ──────────────────────────
            QfFormCard(
              title: l10n.khatamPauseUntilQuestion,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: _canGoBack ? _goToPreviousWindow : null,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Icon(
                        LucideIcons.chevronLeft,
                        size: 14.0,
                        color: _canGoBack
                            ? colors.muted
                            : colors.faint.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Text(
                      _windowLabel(context),
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _canGoNext ? _goToNextWindow : null,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Icon(
                        LucideIcons.chevronRight,
                        size: 14.0,
                        color: _canGoNext
                            ? colors.muted
                            : colors.faint.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ],
              ),
              children: [
                SizedBox(
                  height: 104.0,
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    itemCount: _totalPageCount,
                    itemBuilder: (context, index) {
                      final window = _windowStartForPage(index);
                      return _PauseRangeCalendar(
                        windowStart: window,
                        pauseStart: _pauseStartDate,
                        endDate: _endDate,
                        firstAllowed: _pauseStartDate,
                        lastAllowed: _effectiveLastAllowedEndDate,
                        onDayTapped: _onDayTapped,
                      );
                    },
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                _InfoRow(
                  icon: LucideIcons.calendarRange,
                  text: _isSameDay(_pauseStartDate, _endDate)
                      ? l10n.khatamPauseRangeDays(
                          formatLocalizedShortDate(context, _endDate),
                          _pauseLength,
                        )
                      : l10n.khatamPauseRangeDays(
                          '${formatLocalizedShortDate(context, _pauseStartDate)}'
                          ' → ${formatLocalizedShortDate(context, _endDate)}',
                          _pauseLength,
                        ),
                ),
                if (!widget.isPro) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  _InfoRow(
                    icon: LucideIcons.info,
                    text: l10n.khatamPauseFreeLimitPerPause(_maxDaysPerPause),
                  ),
                ],
              ],
            ),

            const SizedBox(height: QurafySpacing.space4),

            // ── Kartu 2: alasan (opsional) ──────────────────────────────
            QfFormCard(
              title: l10n.khatamPauseReasonTitle,
              children: [
                Text(
                  l10n.khatamPauseOptional,
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Wrap(
                  spacing: QurafySpacing.space2,
                  runSpacing: QurafySpacing.space2,
                  children: [
                    for (final reason in _selectableReasons)
                      QfPill(
                        label: localizedPauseReason(context, reason),
                        isSelected: _selectedReason == reason,
                        // Ikon mengembalikan pemindaian cepat: pengguna
                        // mengenali "Sakit" dari denyut jantungnya sebelum
                        // membaca labelnya.
                        leading: Icon(
                          _reasonIcons[reason] ?? LucideIcons.circleHelp,
                          size: 13.5,
                          color: _selectedReason == reason
                              ? colors.accent
                              : colors.muted,
                        ),
                        onTap: () {
                          setState(() {
                            // Menekan pilihan yang sama membatalkan alasan:
                            // semuanya opsional, jadi harus ada jalan kembali
                            // ke "tanpa alasan".
                            _selectedReason = _selectedReason == reason
                                ? null
                                : reason;
                          });
                        },
                      ),
                  ],
                ),
                if (_selectedReason == PauseReason.other) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  QfTextField(
                    controller: _reasonController,
                    maxLines: 3,
                    maxLength: maxPauseReasonNoteLength,
                    // Alasan punya batas panjang nyata — penghitungnya
                    // membantu pengguna tahu sisa ruang sebelum terpotong.
                    showCounter: true,
                    textCapitalization: TextCapitalization.sentences,
                    hint: l10n.khatamPauseReasonHint,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontSize: 14.5,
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
                l10n.khatamPauseTotalShiftNote(_maxTotalShiftDays),
              ),
            ] else if (!widget.isPro && !_hasQuotaLeft) ...[
              const SizedBox(height: QurafySpacing.space3),
              _buildQuotaNote(
                context,
                l10n.khatamPauseQuotaUsedNote(
                  _maxDaysPerPause,
                  _maxPausesPerPlan,
                ),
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
                    label: l10n.commonCancel,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  flex: 2,
                  child: QfButton(
                    onPressed: _canSubmit ? _handleConfirm : null,
                    variant: QfButtonVariant.dark,
                    size: QfButtonSize.lg,
                    label: widget.isExtension
                        ? l10n.khatamPauseExtendSubmitCta
                        : l10n.khatamPauseNowCta,
                  ),
                ),
              ],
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
    final l10n = context.l10n;

    final effects = <(IconData, String)>[
      (
        LucideIcons.calendarClock,
        l10n.khatamPauseEffectTargetShift(
          formatLocalizedShortDate(context, _projectedTargetDate),
        ),
      ),
      (LucideIcons.hourglass, l10n.khatamPauseOverlayStreakFrozen),
      (LucideIcons.bookOpen, l10n.khatamPauseOverlayReadingAllowed),
      (LucideIcons.bellOff, l10n.khatamPauseEffectNoNotifications),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.khatamPauseEffectsTitle,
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
        ? context.l10n.khatamPauseUnlimitedPro
        : context.l10n.khatamPauseQuotaRemaining(
            _remainingPauses,
            _maxPausesPerPlan,
          );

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

/// Kalender inline 2 minggu pemilih rentang jeda.
///
/// Menampilkan tepat 14 hari (2 baris × 7 kolom, Senin–Minggu) mulai dari
/// [windowStart]. Rentang terpilih ditandai latar `accentFaint` dengan ujung
/// start dan end berupa lingkaran `accentSoft`. Navigasi bulan dikelola
/// pemanggil lewat `QfFormCard.trailing`.
class _PauseRangeCalendar extends StatelessWidget {
  final DateTime windowStart;
  final DateTime pauseStart;
  final DateTime endDate;
  final DateTime firstAllowed;
  final DateTime lastAllowed;
  final ValueChanged<DateTime> onDayTapped;

  const _PauseRangeCalendar({
    required this.windowStart,
    required this.pauseStart,
    required this.endDate,
    required this.firstAllowed,
    required this.lastAllowed,
    required this.onDayTapped,
  });

  static const _dayLabels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
  static const _cellSize = 34.0;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      children: [
        Row(
          children: _dayLabels.map((label) {
            return Expanded(
              child: Center(
                child: Text(
                  label,
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 6.0),
        for (var row = 0; row < 2; row++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: List.generate(7, (col) {
                final day = windowStart.add(Duration(days: row * 7 + col));
                return Expanded(
                  child: _buildDayCell(day, col, colors, typography),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildDayCell(
    DateTime day,
    int col,
    dynamic colors,
    dynamic typography,
  ) {
    final isStart = _isSameDay(day, pauseStart);
    final isEnd = _isSameDay(day, endDate);
    final isMiddle = day.isAfter(pauseStart) && day.isBefore(endDate);
    final isSelectable =
        !day.isBefore(firstAllowed) && !day.isAfter(lastAllowed);
    final isInRange = isStart || isEnd || isMiddle;
    final hasRange = !_isSameDay(pauseStart, endDate);

    final now = DateTime.now();
    final isToday =
        day.year == now.year && day.month == now.month && day.day == now.day;

    Color textColor;
    Color? circleFill;
    Border? circleBorder;

    if (isStart || isEnd) {
      circleFill = colors.accentSoft as Color;
      textColor = colors.accent as Color;
    } else if (isMiddle) {
      textColor = colors.accent as Color;
    } else if (!isSelectable) {
      textColor = (colors.faint as Color).withValues(alpha: 0.4);
    } else {
      textColor = colors.muted as Color;
    }

    if (isToday && !isStart && !isEnd) {
      if (isSelectable) {
        circleBorder = Border.all(
          color: colors.accentDeep as Color,
          width: 1.5,
        );
        textColor = colors.accentDeep as Color;
      } else {
        circleBorder = Border.all(
          color: (colors.accentDeep as Color).withValues(alpha: 0.35),
          width: 1.0,
        );
        textColor = (colors.faint as Color).withValues(alpha: 0.4);
      }
    }

    final isMonday = col == 0;
    final isSunday = col == 6;

    final dayWidget = SizedBox(
      height: _cellSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isInRange && hasRange)
            Positioned.fill(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: (isMiddle || isEnd)
                            ? colors.accentFaint as Color
                            : Colors.transparent,
                        borderRadius: (isMiddle || isEnd) && isMonday
                            ? const BorderRadius.horizontal(
                                left: Radius.circular(17.0),
                              )
                            : BorderRadius.zero,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: (isMiddle || isStart)
                            ? colors.accentFaint as Color
                            : Colors.transparent,
                        borderRadius: (isMiddle || isStart) && isSunday
                            ? const BorderRadius.horizontal(
                                right: Radius.circular(17.0),
                              )
                            : BorderRadius.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Container(
            width: _cellSize,
            height: _cellSize,
            decoration: BoxDecoration(
              color: circleFill,
              shape: BoxShape.circle,
              border: circleBorder,
            ),
            child: Center(
              child: Text(
                '${day.day}',
                style: typography.caption.copyWith(
                  color: textColor,
                  fontWeight: isInRange || isToday
                      ? FontWeight.w600
                      : FontWeight.normal,
                  fontSize: 12.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!isSelectable && !isStart) return dayWidget;

    return GestureDetector(
      onTap: () => onDayTapped(day),
      behavior: HitTestBehavior.opaque,
      child: dayWidget,
    );
  }
}

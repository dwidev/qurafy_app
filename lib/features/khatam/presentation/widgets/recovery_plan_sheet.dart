import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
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

/// Bottom sheet "Sesuaikan jadwal khatam" — Smart Recovery.
///
/// Isinya cuma satu keputusan: seberapa longgar sisa jadwalnya. Karena itu
/// bentuknya dijaga sesederhana [EditPlanSheet]: judul + satu baris konteks,
/// satu kartu keputusan, kaki yang menjelaskan akibatnya, lalu CTA. Tiap
/// pilihan yang layak disimpan jadi chip — supaya akibatnya terbaca sebelum
/// ditekan, bukan setelah.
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
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _startDate = todayDate();

    _originalTargetDate = DateTime(
      widget.plan.targetDate.year,
      widget.plan.targetDate.month,
      widget.plan.targetDate.day,
    );

    _missedDays =
        widget.overview?.missedDaysCount ?? widget.overview?.missedDays ?? 1;
    if (_missedDays <= 0) _missedDays = 1;

    // Awal yang tenang: tenggat dimundurkan sejumlah hari yang terlewat,
    // sehingga porsi harian yang sudah dijalani tidak berubah.
    _selectedTargetDate = _relaxedTargetDate;
  }

  /// `30 hari` — sama dengan panjang rencana bawaan. Dipakai saat tanggal lama
  /// sudah lewat sehingga tak bisa ditawarkan lagi sebagai tenggat.
  DateTime get _restDate => targetDateForDays(_startDate, 30);

  /// Mundurkan tenggat lama sejumlah hari yang terlewat. Kalau tenggat lamanya
  /// sudah lewat, jadwal segar 30 hari lebih masuk akal daripada tanggal di
  /// masa lalu.
  DateTime get _relaxedTargetDate => _originalTargetDate.isAfter(_startDate)
      ? _originalTargetDate.add(Duration(days: _missedDays))
      : _restDate;

  /// Tenggat paling awal yang boleh dipilih: **besok**. "Selesai hari ini" tak
  /// pernah masuk akal — porsi hari ini sudah terlanjur terlewat, dan backend
  /// menolak regenerasi dengan sisa hari nol.
  DateTime get _earliestTargetDate => _startDate.add(const Duration(days: 1));

  /// Tenggat dari mana pemulihan ini berangkat. Kalau tenggat lama sudah lewat
  /// (atau jatuh hari ini), tak ada lagi yang bisa "dipertahankan": patokannya
  /// jadwal segar 30 hari. Dipakai sebagai batas bawah pemilihan tanggal.
  ///
  /// Dijepit ke [_earliestTargetDate] supaya tanggal itu tidak sekaligus jadi
  /// satu-satunya pilihan: mempertahankan tenggat yang sudah lewat sama saja
  /// menawarkan jadwal tanpa sisa hari.
  DateTime get _baselineTargetDate {
    final baseline = _originalTargetDate.isAfter(_earliestTargetDate)
        ? _originalTargetDate
        : _relaxedTargetDate;
    return baseline.isAfter(_earliestTargetDate)
        ? baseline
        : _earliestTargetDate;
  }

  /// Tenggat lama masih bisa dipertahankan? Hanya selama tanggalnya masih di
  /// depan — tanggal yang sudah lewat atau jatuh hari ini tak menyisakan satu
  /// hari pun untuk membaca.
  bool get _canKeepOriginalTarget =>
      _originalTargetDate.isAfter(_earliestTargetDate);

  /// Besar pergeseran yang tercapai dengan menekan chip "mundur". Diukur dari
  /// tenggat lama supaya sejalan dengan baris pergeseran, tapi tak pernah nol —
  /// kalau tenggat lama sudah lewat, patokannya [_baselineTargetDate].
  int get _relaxedShiftDays =>
      _relaxedTargetDate.difference(_baselineTargetDate).inDays;

  String get _relaxedShiftLabel => 'Mundur $_relaxedShiftDays hari';

  int _dayCountOf(DateTime date) => inclusiveDayCount(_startDate, date);

  Future<void> _pickCustomDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedTargetDate,
      firstDate: _baselineTargetDate,
      lastDate: _startDate.add(const Duration(days: 365 * 3)),
    );

    if (picked != null) {
      setState(() => _selectedTargetDate = picked);
    }
  }

  void _handleConfirm() {
    setState(() {
      _isSubmitting = true;
    });

    context.read<KhatamPlanBloc>().add(
      RegenerateKhatamPlanEvent(
        planId: widget.plan.id,
        targetDate: formatIsoDate(_selectedTargetDate),
        operation: RegenerateOperation.smartRecovery,
      ),
    );
  }

  /// Posisi bacaan terakhir yang benar-benar tercatat.
  ReadingPosition? get _lastReadPosition {
    final fromToday = widget.overview?.todaySchedule?.lastReadPosition;
    if (fromToday != null) return fromToday;

    if ((widget.overview?.completedDays ?? 0) > 0 &&
        widget.overview?.schedules.isNotEmpty == true) {
      final completed = widget.overview!.schedules
          .where((s) => s.isCompleted)
          .toList();
      if (completed.isNotEmpty) return completed.last.endPosition;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final remainingDays = _dayCountOf(_selectedTargetDate);
    final validRemainingDays = remainingDays > 0 ? remainingDays : 1;

    const totalPages = 604;
    final readPages = _lastReadPosition?.page ?? 0;
    final remainingPages = (totalPages - readPages).clamp(0, totalPages);
    final estPagesPerDay = (remainingPages / validRemainingDays).ceil();

    final progressPct = widget.overview?.progressPercentage.round() ?? 0;
    final completedDays = widget.overview?.completedDays ?? 0;
    final progressLine = completedDays > 0
        ? 'Hari $completedDays selesai · $progressPct%'
        : 'Belum ada hari yang selesai';

    // Rentang tenggat: dari tenggat lama ke tanggal yang dipilih sekarang.
    final targetRange =
        '${formatShortDate(_originalTargetDate)} → '
        '${formatShortDate(_selectedTargetDate)}';

    // Pergeseran selalu diukur dari tenggat lama — angka ini yang menjelaskan
    // chip di atasnya. Karena tanggal tak pernah bisa maju, [shiftDays] tak
    // pernah negatif.
    final shiftDays = _selectedTargetDate
        .difference(_originalTargetDate)
        .inDays;
    final shiftLabel = shiftDays > 0 ? 'mundur $shiftDays hari' : 'tetap';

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
                    'Sesuaikan jadwal khatam',
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 19.0,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    'Ada $_missedDays hari tilawah yang terlewat. Pilih '
                    'tenggat baru; sisa jadwalmu disusun ulang mengikutinya.',
                    style: typography.body.copyWith(
                      color: colors.muted,
                      fontSize: 13.0,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),

                  // Isi yang bisa menggulir di layar pendek — judul di atas dan
                  // CTA di bawah tetap tinggal di tempatnya.
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Satu blok berjudul untuk keputusan tunggal layar
                          // ini, sama seperti `_FormCard` di "Jeda rencana".
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(QurafySpacing.space4),
                            decoration: BoxDecoration(
                              color: colors.edgeSoft,
                              borderRadius: BorderRadius.circular(14.0),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Selesai pada',
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                // Padding atas menampung badge yang menggantung
                                // di atas chip, bukan jarak antar-baris.
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Wrap(
                                    spacing: QurafySpacing.space2,
                                    runSpacing: QurafySpacing.space2 + 6.0,
                                    children: [
                                      // "Tetap" hanya masuk akal selagi tenggat
                                      // lamanya masih di depan. Lewat dari itu,
                                      // tanggal itu memang tak bisa dipertahankan
                                      // dan chipnya hilang — bukan mati.
                                      if (_canKeepOriginalTarget)
                                        _TargetChip(
                                          label: 'Tetap',
                                          isSelected: isSameDate(
                                            _selectedTargetDate,
                                            _originalTargetDate,
                                          ),
                                          onTap: () => setState(
                                            () => _selectedTargetDate =
                                                _originalTargetDate,
                                          ),
                                        ),
                                      // Besar pergeseran terhadap tenggat lama.
                                      // Tidak pernah nol: kalau tanggal lama
                                      // sudah lewat, mundurnya dihitung dari
                                      // patokan yang tak bisa maju.
                                      //
                                      // Badge "Disarankan" melayang di atas chip
                                      // ini, bukan diselipkan ke dalam labelnya —
                                      // labelnya tetap pendek dan deretan chip
                                      // tetap satu baris.
                                      _RecommendedChip(
                                        label: _relaxedShiftLabel,
                                        isSelected: isSameDate(
                                          _selectedTargetDate,
                                          _relaxedTargetDate,
                                        ),
                                        onTap: () => setState(
                                          () => _selectedTargetDate =
                                              _relaxedTargetDate,
                                        ),
                                      ),
                                      _TargetChip(
                                        label: 'Pilih tanggal',
                                        icon: LucideIcons.calendar,
                                        isSelected:
                                            !isSameDate(
                                              _selectedTargetDate,
                                              _originalTargetDate,
                                            ) &&
                                            !isSameDate(
                                              _selectedTargetDate,
                                              _relaxedTargetDate,
                                            ),
                                        onTap: _pickCustomDate,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space4),

                                // Rentangnya, lalu besar pergeserannya — dua
                                // angka yang menjawab chip di atasnya.
                                Text(
                                  targetRange,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2.0),
                                Text(
                                  shiftLabel,
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                    fontSize: 12.0,
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space4),
                                Divider(height: 1, color: colors.edge),
                                const SizedBox(height: QurafySpacing.space3),
                                _SummaryRow(
                                  label: 'Progres',
                                  value: progressLine,
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                _SummaryRow(
                                  label: 'Target harian',
                                  value: '≈ $estPagesPerDay halaman',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space5),
                        ],
                      ),
                    ),
                  ),

                  // Catatan tenang di kaki: bukan keputusan pengguna, jadi tak
                  // perlu berbagi bentuk dengan isian di atasnya.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1.0),
                        child: Icon(
                          LucideIcons.shieldCheck,
                          size: 13.0,
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(width: QurafySpacing.space2),
                      Expanded(
                        child: Text(
                          'Riwayat bacaan yang sudah selesai dan catatan '
                          'refleksimu tetap utuh.',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space5),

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
                          onPressed: _isSubmitting ? null : _handleConfirm,
                          variant: QfButtonVariant.dark,
                          size: QfButtonSize.lg,
                          label: 'Perbarui jadwal',
                        ),
                      ),
                    ],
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

/// Chip "mundur N hari" dengan badge **Disarankan** melayang di atasnya.
///
/// Badge-nya sengaja keluar dari aliran chip dan menempel di atas tepi atasnya,
/// supaya label chip tetap sependek chip lain dan deretannya tidak pecah ke
/// baris kedua. Padding atas pada [Wrap] di pemanggil menyediakan ruang untuk
/// bagian yang menggantung ini.
class _RecommendedChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RecommendedChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        _TargetChip(label: label, isSelected: isSelected, onTap: onTap),
        Positioned(
          top: -15.0,
          left: 6.0,
          child: Container(
            // Padding simetris di semua sisi: tinggi badge lahir dari isinya,
            // dan keterpusatan datang dari ruang yang sama besar di atas-bawah
            // — bukan dari angka yang dipatok.
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
            decoration: BoxDecoration(
              // Gradasi hijau yang sama dengan `QfProgressBar`: penanda ini
              // bicara soal porsi bacaan, jadi memakai warna progres, bukan
              // blok `accent` rata.
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: isDark
                    ? const [Color(0xFF86EFAC), Color(0xFF22C55E)]
                    : const [Color(0xFF22C55E), Color(0xFF15803D)],
              ),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              // Garis tipis sewarna kartu memisahkan badge dari tepi chip yang
              // dilewatinya, jadi keduanya tidak saling menempel.
              border: Border.all(color: colors.edgeSoft, width: 1.5),
            ),
            // Label terpanjang ("Mundur 30 hari") tetap muat tanpa membungkus:
            // badge ini tidak boleh melebar sampai menutupi chip tetangga.
            child: Text(
              'Disarankan',
              maxLines: 1,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                // Di mode gelap gradasinya hijau muda, jadi teks putih masih
                // terbaca; di mode terang gradasinya pekat dan teks harus putih.
                color: Colors.white,
                fontSize: 9.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Chip tenggat — pil lembut. Terpilih ditandai blok `accentSoft` + centang
/// hijau, bahasa yang sama dengan chip alasan di "Jeda rencana"; pilihan yang
/// tidak tersedia tinggal lebih pucat tanpa aksen.
///
/// [onTap] `null` membuat pilihan tidak bisa ditekan (mis. "Tetap `<tanggal>`"
/// saat tanggal itu sudah lewat atau jatuh hari ini).
class _TargetChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback? onTap;

  const _TargetChip({
    required this.label,
    required this.isSelected,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final isEnabled = onTap != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      child: AnimatedContainer(
        duration: QurafyTheme.motionFast,
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space3,
          vertical: QurafySpacing.space2,
        ),
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(
            color: isSelected
                ? colors.accent.withValues(alpha: 0.5)
                : (isEnabled ? colors.edge : colors.edgeSoft),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(LucideIcons.check, size: 13.5, color: colors.accent),
              const SizedBox(width: 5.0),
            ] else if (icon != null) ...[
              Icon(
                icon,
                size: 13.5,
                color: isEnabled ? colors.muted : colors.faint,
              ),
              const SizedBox(width: 5.0),
            ],
            // Label bisa panjang (nama tanggal) — dibatasi lalu dipotong
            // ellipsis agar tidak meluber di layar sempit.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160.0),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: isSelected
                      ? colors.accent
                      : (isEnabled ? colors.ink : colors.faint),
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
/// yang sama dengan `_SummaryRow` di [EditPlanSheet].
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

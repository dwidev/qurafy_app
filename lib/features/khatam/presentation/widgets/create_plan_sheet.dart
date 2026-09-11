import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/data/quran_data.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/widgets/qf_loading_dialog.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';

enum StartMode { juz, surahAyat, halaman }

const List<int> _juzStartPages = [
  1,
  22,
  42,
  62,
  82,
  102,
  121,
  142,
  162,
  182,
  201,
  222,
  242,
  262,
  282,
  302,
  322,
  342,
  362,
  382,
  402,
  422,
  442,
  462,
  482,
  502,
  522,
  542,
  562,
  582,
];

const int _totalQuranPages = 604;
const int _totalQuranVerses = 6236;

int _getJuzForPage(int page) {
  for (int i = _juzStartPages.length - 1; i >= 0; i--) {
    if (page >= _juzStartPages[i]) {
      return i + 1;
    }
  }
  return 1;
}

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

class CreatePlanSheet extends StatefulWidget {
  final VoidCallback? onCreatePlan;
  final String? planId;
  final String? initialName;
  final int? initialTargetDays;
  final DateTime? initialStartDate;
  final DateTime? initialTargetDate;
  final int? initialStartJuz;
  final int? initialStartSurah;
  final int? initialStartVerse;
  final int? initialStartPage;

  const CreatePlanSheet({
    super.key,
    this.onCreatePlan,
    this.planId,
    this.initialName,
    this.initialTargetDays,
    this.initialStartDate,
    this.initialTargetDate,
    this.initialStartJuz,
    this.initialStartSurah,
    this.initialStartVerse,
    this.initialStartPage,
  });

  @override
  State<CreatePlanSheet> createState() => _CreatePlanSheetState();
}

class _CreatePlanSheetState extends State<CreatePlanSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _verseController;
  late final TextEditingController _pageController;
  late final ScrollController _juzScrollController;

  StartMode _startMode = StartMode.juz;
  int _selectedJuz = 1;
  int _selectedSurah = 1;
  int _selectedVerse = 1;
  int _selectedPage = 1;

  late DateTime _startDate;
  late DateTime _targetDate;
  int _targetDays = 30;
  int? _selectedPresetDays = 30;

  bool _isCanceling = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.planId != null && widget.planId!.isNotEmpty;

  SurahModel get _currentSurah =>
      quranSurahs[(_selectedSurah - 1).clamp(0, quranSurahs.length - 1)];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _nameController = TextEditingController(
      text: widget.initialName ?? 'Ramadan Challenge',
    );

    _startDate = widget.initialStartDate != null
        ? DateTime(
            widget.initialStartDate!.year,
            widget.initialStartDate!.month,
            widget.initialStartDate!.day,
          )
        : today;

    if (widget.initialTargetDate != null) {
      _targetDate = DateTime(
        widget.initialTargetDate!.year,
        widget.initialTargetDate!.month,
        widget.initialTargetDate!.day,
      );
      _targetDays = _targetDate.difference(_startDate).inDays + 1;
      if (_targetDays < 1) _targetDays = 1;
      _selectedPresetDays = [30, 60, 90, 180].contains(_targetDays)
          ? _targetDays
          : null;
    } else if (widget.initialTargetDays != null) {
      _targetDays = widget.initialTargetDays!;
      _targetDate = _startDate.add(Duration(days: _targetDays - 1));
      _selectedPresetDays = [30, 60, 90, 180].contains(_targetDays)
          ? _targetDays
          : null;
    } else {
      _targetDays = 30;
      _targetDate = _startDate.add(const Duration(days: 29));
      _selectedPresetDays = 30;
    }

    if (widget.initialStartSurah != null) {
      _startMode = StartMode.surahAyat;
      _selectedSurah = widget.initialStartSurah!.clamp(1, 114);
      _selectedVerse = (widget.initialStartVerse ?? 1).clamp(
        1,
        _currentSurah.totalVerses,
      );
    } else if (widget.initialStartPage != null &&
        widget.initialStartJuz == null) {
      _startMode = StartMode.halaman;
      _selectedPage = widget.initialStartPage!.clamp(1, _totalQuranPages);
    } else if (widget.initialStartJuz != null) {
      _startMode = StartMode.juz;
      _selectedJuz = widget.initialStartJuz!;
    } else {
      _startMode = StartMode.juz;
      _selectedJuz = 1;
    }

    _verseController = TextEditingController(text: '$_selectedVerse');
    _pageController = TextEditingController(text: '$_selectedPage');
    _juzScrollController = ScrollController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _verseController.dispose();
    _pageController.dispose();
    _juzScrollController.dispose();
    super.dispose();
  }

  String _formatDateDisplay(DateTime dt) {
    return '${dt.day} ${_monthNames[dt.month - 1]} ${dt.year}';
  }

  String _formatIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool _isDateToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  void _selectJuz(int juz) {
    setState(() {
      _selectedJuz = juz;
    });
  }

  void _selectSurah(int surahNumber) {
    final clampedSurah = surahNumber.clamp(1, 114);
    final surah = quranSurahs[clampedSurah - 1];
    setState(() {
      _selectedSurah = clampedSurah;
      if (_selectedVerse > surah.totalVerses) {
        _selectedVerse = 1;
      }
      _verseController.text = '$_selectedVerse';
    });
  }

  void _changeVerse(int delta) {
    final newVerse = (_selectedVerse + delta).clamp(
      1,
      _currentSurah.totalVerses,
    );
    setState(() {
      _selectedVerse = newVerse;
      _verseController.text = '$newVerse';
    });
  }

  void _onVerseFieldChanged(String val) {
    final parsed = int.tryParse(val);
    if (parsed != null) {
      final clamped = parsed.clamp(1, _currentSurah.totalVerses);
      setState(() {
        _selectedVerse = clamped;
      });
    }
  }

  void _changePage(int delta) {
    final newPage = (_selectedPage + delta).clamp(1, _totalQuranPages);
    setState(() {
      _selectedPage = newPage;
      _pageController.text = '$newPage';
    });
  }

  void _onPageFieldChanged(String val) {
    final parsed = int.tryParse(val);
    if (parsed != null) {
      final clamped = parsed.clamp(1, _totalQuranPages);
      setState(() {
        _selectedPage = clamped;
      });
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate.isBefore(today) ? today : _startDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365 * 3)),
    );

    if (picked != null) {
      final normalizedPicked = DateTime(picked.year, picked.month, picked.day);
      setState(() {
        _startDate = normalizedPicked;
        if (_selectedPresetDays != null) {
          _targetDate = _startDate.add(
            Duration(days: _selectedPresetDays! - 1),
          );
        } else if (_targetDate.isBefore(_startDate)) {
          _targetDate = _startDate;
          _targetDays = 1;
        } else {
          _targetDays = _targetDate.difference(_startDate).inDays + 1;
        }
      });
    }
  }

  void _selectPresetDays(int days) {
    setState(() {
      _selectedPresetDays = days;
      _targetDays = days;
      _targetDate = _startDate.add(Duration(days: days - 1));
    });
  }

  Future<void> _pickTargetDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: _startDate,
      lastDate: _startDate.add(const Duration(days: 365 * 3)),
    );
    if (picked != null) {
      final normalizedPicked = DateTime(picked.year, picked.month, picked.day);
      setState(() {
        _targetDate = normalizedPicked;
        _targetDays = _targetDate.difference(_startDate).inDays + 1;
        if (_targetDays < 1) _targetDays = 1;
        _selectedPresetDays = [30, 60, 90, 180].contains(_targetDays)
            ? _targetDays
            : null;
      });
    }
  }

  Future<void> _openSurahPickerModal() async {
    final selected = await showModalBottomSheet<SurahModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) =>
          _SurahPickerSheet(initialSurahNumber: _selectedSurah),
    );

    if (selected != null) {
      _selectSurah(selected.number);
    }
  }

  Future<bool?> _showCancelConfirmDialog() {
    final colors = context.colors;
    final typography = context.typography;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          'Batalkan Target Khatam?',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin membatalkan rencana khatam ini? Riwayat bacaan yang sudah tercatat akan tetap tersimpan.',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Kembali',
              style: typography.body.copyWith(color: colors.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Ya, Batalkan',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showConflictDialog() {
    final colors = context.colors;
    final typography = context.typography;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          'Rencana Khatam Masih Aktif',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Anda masih memiliki rencana khatam yang sedang berjalan. Selesaikan atau batalkan rencana aktif tersebut terlebih dahulu sebelum membuat rencana baru.',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Mengerti',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCancelPlan() async {
    final confirm = await _showCancelConfirmDialog();
    if (!mounted || confirm != true) return;

    setState(() {
      _isCanceling = true;
    });

    QfLoadingDialog.show(context);
    context.read<KhatamPlanBloc>().add(CancelKhatamPlanEvent(widget.planId!));
  }

  void _handleSubmitPlan() {
    final planName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Ramadan Challenge';

    final startDateStr = _formatIsoDate(_startDate);
    final targetDateStr = _formatIsoDate(_targetDate);

    ReadingPosition startPos;
    switch (_startMode) {
      case StartMode.juz:
        startPos = ReadingPosition(juz: _selectedJuz);
        break;
      case StartMode.surahAyat:
        startPos = ReadingPosition(
          surah: _selectedSurah,
          verse: _selectedVerse,
          surahName: _currentSurah.name,
        );
        break;
      case StartMode.halaman:
        startPos = ReadingPosition(page: _selectedPage);
        break;
    }

    setState(() {
      _isSubmitting = true;
    });

    QfLoadingDialog.show(context);

    if (_isEditing) {
      context.read<KhatamPlanBloc>().add(
        RegenerateKhatamPlanEvent(
          planId: widget.planId!,
          targetDate: targetDateStr,
        ),
      );
    } else {
      context.read<KhatamPlanBloc>().add(
        CreateNewKhatamPlanEvent(
          CreatePlanParams(
            name: planName,
            startDate: startDateStr,
            targetDate: targetDateStr,
            startPosition: startPos,
            startSource: 'manual',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final totalDays = _targetDays <= 0 ? 1 : _targetDays;
    final summary = _calculateSummary(totalDays);

    return BlocListener<KhatamPlanBloc, KhatamPlanState>(
      listener: (context, state) {
        if (state is KhatamPlanEmpty) {
          if (_isCanceling) {
            _isCanceling = false;
            QfLoadingDialog.hide(context);
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Target khatam berhasil dibatalkan.'),
              ),
            );
          }
        } else if (state is KhatamPlanLoaded) {
          if (_isSubmitting) {
            _isSubmitting = false;
            QfLoadingDialog.hide(context);
            widget.onCreatePlan?.call();
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _isEditing
                      ? 'Target khatam berhasil diperbarui.'
                      : 'Target khatam baru berhasil dibuat.',
                ),
              ),
            );
          }
        } else if (state is KhatamPlanError) {
          if (_isCanceling || _isSubmitting) {
            _isCanceling = false;
            _isSubmitting = false;
            QfLoadingDialog.hide(context);

            final isConflict =
                state.message.contains('409') ||
                state.message.contains('KHATAM_PLAN_ALREADY_ACTIVE') ||
                state.message.toLowerCase().contains('already has an active') ||
                state.message.toLowerCase().contains('masih memiliki');

            if (isConflict) {
              _showConflictDialog();
            } else {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(state.message)));
            }
          }
        }
      },
      child: DraggableScrollableSheet(
        initialChildSize: 0.90,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // Top Drag Handle & Header Row
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.edge,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isEditing
                                    ? 'Ubah Target Khatam'
                                    : 'Target Khatam Baru',
                                style: typography.heading.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.ink,
                                  fontSize: 20,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _isEditing
                                    ? 'Perbarui jadwal rencana khatam Anda.'
                                    : 'Tentukan jadwal & target khatam harian.',
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.edgeSoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                LucideIcons.x,
                                color: colors.ink,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(color: colors.edgeSoft, height: 1),

                // Scrollable Form Content
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      // 1. NAMA PLAN
                      _buildSectionLabel('NAMA PLAN', colors, typography),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        maxLength: 100,
                        textCapitalization: TextCapitalization.words,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Contoh: Ramadan 1447H Challenge',
                          hintStyle: typography.body.copyWith(
                            color: colors.faint,
                          ),
                          counterText: '',
                          filled: true,
                          fillColor: colors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusMd,
                            ),
                            borderSide: BorderSide(
                              color: colors.edge,
                              width: 1,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusMd,
                            ),
                            borderSide: BorderSide(
                              color: colors.edge,
                              width: 1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusMd,
                            ),
                            borderSide: BorderSide(
                              color: colors.accent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 2. TANGGAL MULAI
                      _buildSectionLabel('TANGGAL MULAI', colors, typography),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _pickStartDate,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusMd,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusMd,
                            ),
                            border: Border.all(color: colors.edge, width: 1),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.calendar,
                                size: 18,
                                color: colors.muted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _formatDateDisplay(_startDate),
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (_isDateToday(_startDate)) ...[
                                QfChip(
                                  label: 'Hari Ini',
                                  variant: QfChipVariant.completed,
                                  shape: QfChipShape.square,
                                ),
                                const SizedBox(width: 8),
                              ],
                              Icon(
                                LucideIcons.chevronDown,
                                size: 16,
                                color: colors.faint,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 3. MULAI DARI
                      _buildSectionLabel('MULAI DARI', colors, typography),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colors.edgeSoft,
                          borderRadius: BorderRadius.circular(
                            QurafySpacing.radiusMd,
                          ),
                        ),
                        child: Row(
                          children: [
                            _buildSegmentTab(
                              label: 'Juz',
                              mode: StartMode.juz,
                              colors: colors,
                              typography: typography,
                            ),
                            _buildSegmentTab(
                              label: 'Surah:Ayat',
                              mode: StartMode.surahAyat,
                              colors: colors,
                              typography: typography,
                            ),
                            _buildSegmentTab(
                              label: 'Halaman',
                              mode: StartMode.halaman,
                              colors: colors,
                              typography: typography,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Sub-fields according to mode
                      if (_startMode == StartMode.juz) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pilih Juz Awal:',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'Hal. ${_juzStartPages[_selectedJuz - 1]}',
                              style: typography.caption.copyWith(
                                color: colors.faint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 44,
                          child: ListView.separated(
                            controller: _juzScrollController,
                            scrollDirection: Axis.horizontal,
                            itemCount: 30,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final juz = index + 1;
                              final isSelected = _selectedJuz == juz;
                              return InkWell(
                                onTap: () => _selectJuz(juz),
                                borderRadius: BorderRadius.circular(
                                  QurafySpacing.radiusMd,
                                ),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colors.accent
                                        : colors.surface,
                                    borderRadius: BorderRadius.circular(
                                      QurafySpacing.radiusMd,
                                    ),
                                    border: Border.all(
                                      color: isSelected
                                          ? colors.accent
                                          : colors.edge,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    '$juz',
                                    style: typography.body.copyWith(
                                      color: isSelected
                                          ? colors.onAccent
                                          : colors.ink,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ] else if (_startMode == StartMode.surahAyat) ...[
                        Text(
                          'Pilih Surah & Ayat Awal:',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Surah Picker Card
                        InkWell(
                          onTap: _openSurahPickerModal,
                          borderRadius: BorderRadius.circular(
                            QurafySpacing.radiusMd,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(
                                QurafySpacing.radiusMd,
                              ),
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
                                    borderRadius: BorderRadius.circular(
                                      QurafySpacing.radiusSm,
                                    ),
                                  ),
                                  child: Text(
                                    '$_selectedSurah',
                                    style: typography.label.copyWith(
                                      color: colors.ink,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _currentSurah.name,
                                        style: typography.body.copyWith(
                                          color: colors.ink,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${_currentSurah.translation} • ${_currentSurah.totalVerses} ayat',
                                        style: typography.caption.copyWith(
                                          color: colors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  _currentSurah.arabicName,
                                  style: typography.arabic.copyWith(
                                    fontSize: 18,
                                    color: colors.ink,
                                    height: 1.2,
                                  ),
                                  textDirection: TextDirection.rtl,
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  LucideIcons.chevronDown,
                                  size: 16,
                                  color: colors.faint,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Verse Stepper Input
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ayat ke-',
                                style: typography.body.copyWith(
                                  color: colors.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            _buildStepperControl(
                              valueText: '$_selectedVerse',
                              canDecrement: _selectedVerse > 1,
                              canIncrement:
                                  _selectedVerse < _currentSurah.totalVerses,
                              onDecrement: () => _changeVerse(-1),
                              onIncrement: () => _changeVerse(1),
                              controller: _verseController,
                              onSubmitted: _onVerseFieldChanged,
                              colors: colors,
                              typography: typography,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Maksimal ${_currentSurah.totalVerses} ayat untuk Surah ${_currentSurah.name}',
                          style: typography.caption.copyWith(
                            color: colors.faint,
                          ),
                        ),
                      ] else if (_startMode == StartMode.halaman) ...[
                        Text(
                          'Pilih Halaman Awal:',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Nomor Halaman (1-604)',
                                style: typography.body.copyWith(
                                  color: colors.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            _buildStepperControl(
                              valueText: '$_selectedPage',
                              canDecrement: _selectedPage > 1,
                              canIncrement: _selectedPage < _totalQuranPages,
                              onDecrement: () => _changePage(-1),
                              onIncrement: () => _changePage(1),
                              controller: _pageController,
                              onSubmitted: _onPageFieldChanged,
                              colors: colors,
                              typography: typography,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Halaman $_selectedPage dari $_totalQuranPages (Juz ${_getJuzForPage(_selectedPage)})',
                          style: typography.caption.copyWith(
                            color: colors.faint,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // 4. TARGET WAKTU
                      _buildSectionLabel('TARGET WAKTU', colors, typography),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [30, 60, 90, 180].map((daysNum) {
                          final isSelected = _selectedPresetDays == daysNum;
                          return InkWell(
                            onTap: () => _selectPresetDays(daysNum),
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusMd,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected ? colors.ink : colors.surface,
                                borderRadius: BorderRadius.circular(
                                  QurafySpacing.radiusMd,
                                ),
                                border: Border.all(
                                  color: isSelected ? colors.ink : colors.edge,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '$daysNum hari',
                                style: typography.body.copyWith(
                                  color: isSelected
                                      ? colors.paper
                                      : colors.body,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),

                      // Custom Target Date Selector
                      InkWell(
                        onTap: _pickTargetDate,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusMd,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusMd,
                            ),
                            border: Border.all(color: colors.edge, width: 1),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.calendar,
                                size: 18,
                                color: colors.muted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Target Selesai: ${_formatDateDisplay(_targetDate)}',
                                      style: typography.body.copyWith(
                                        color: colors.ink,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Durasi: $_targetDays hari',
                                      style: typography.caption.copyWith(
                                        color: colors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                LucideIcons.chevronDown,
                                size: 16,
                                color: colors.faint,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 5. RINGKASAN PLAN (Jadwal Harian)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(
                            QurafySpacing.radiusLg,
                          ),
                          border: Border.all(
                            color: colors.accent.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      LucideIcons.bookOpen,
                                      size: 16,
                                      color: colors.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Jadwal Harian',
                                      style: typography.body.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                                QfChip(
                                  label: '$_targetDays Hari',
                                  variant: QfChipVariant.completed,
                                  shape: QfChipShape.square,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              summary.description,
                              style: typography.body.copyWith(
                                color: colors.body,
                                height: 1.45,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom Action Buttons
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      top: BorderSide(color: colors.edgeSoft, width: 1),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSubmitting || _isCanceling
                              ? null
                              : _handleSubmitPlan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.ink,
                            foregroundColor: colors.paper,
                            disabledBackgroundColor: colors.edgeSoft,
                            disabledForegroundColor: colors.faint,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                QurafySpacing.radiusMd,
                              ),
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
                                  _isEditing ? 'Perbarui Plan' : 'Mulai Plan',
                                  style: typography.body.copyWith(
                                    color: colors.paper,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                        ),
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _isSubmitting || _isCanceling
                                ? null
                                : _handleCancelPlan,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: colors.edge, width: 1.0),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  QurafySpacing.radiusMd,
                                ),
                              ),
                            ),
                            child: Text(
                              'Batalkan Target Khatam',
                              style: typography.body.copyWith(
                                color: colors.muted,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionLabel(
    String label,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Text(
      label,
      style: typography.caption.copyWith(
        color: colors.faint,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildSegmentTab({
    required String label,
    required StartMode mode,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final isSelected = _startMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _startMode = mode;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: typography.caption.copyWith(
                color: isSelected ? colors.ink : colors.muted,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepperControl({
    required String valueText,
    required bool canDecrement,
    required bool canIncrement,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
    required TextEditingController controller,
    required ValueChanged<String> onSubmitted,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: canDecrement ? onDecrement : null,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              border: Border.all(
                color: canDecrement ? colors.edge : colors.edgeSoft,
                width: 1,
              ),
            ),
            child: Icon(
              LucideIcons.minus,
              size: 16,
              color: canDecrement ? colors.ink : colors.faint,
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 58,
          height: 36,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            onChanged: onSubmitted,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(color: colors.edge, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(color: colors.edge, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(color: colors.accent, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: canIncrement ? onIncrement : null,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              border: Border.all(
                color: canIncrement ? colors.edge : colors.edgeSoft,
                width: 1,
              ),
            ),
            child: Icon(
              LucideIcons.plus,
              size: 16,
              color: canIncrement ? colors.ink : colors.faint,
            ),
          ),
        ),
      ],
    );
  }

  ({String description, double pagesPerDay, int versesPerDay})
  _calculateSummary(int totalDays) {
    String startPointText = '';
    int remainingPages = 604;
    int remainingVerses = _totalQuranVerses;

    switch (_startMode) {
      case StartMode.juz:
        startPointText = 'Juz $_selectedJuz sampai 30';
        final startPage = _juzStartPages[_selectedJuz - 1];
        remainingPages = (_totalQuranPages - startPage + 1).clamp(
          1,
          _totalQuranPages,
        );
        remainingVerses =
            ((remainingPages / _totalQuranPages) * _totalQuranVerses)
                .round()
                .clamp(1, _totalQuranVerses);
        break;
      case StartMode.surahAyat:
        startPointText =
            'QS. ${_currentSurah.name} [$_selectedSurah]:$_selectedVerse sampai akhir';
        int versesBefore = 0;
        for (int i = 0; i < _selectedSurah - 1; i++) {
          versesBefore += quranSurahs[i].totalVerses;
        }
        versesBefore += (_selectedVerse - 1);
        remainingVerses = (_totalQuranVerses - versesBefore).clamp(
          1,
          _totalQuranVerses,
        );
        remainingPages =
            ((remainingVerses / _totalQuranVerses) * _totalQuranPages)
                .ceil()
                .clamp(1, _totalQuranPages);
        break;
      case StartMode.halaman:
        startPointText = 'Halaman $_selectedPage sampai $_totalQuranPages';
        remainingPages = (_totalQuranPages - _selectedPage + 1).clamp(
          1,
          _totalQuranPages,
        );
        remainingVerses =
            ((remainingPages / _totalQuranPages) * _totalQuranVerses)
                .round()
                .clamp(1, _totalQuranVerses);
        break;
    }

    final pagesPerDay = remainingPages / totalDays;
    final versesPerDay = (remainingVerses / totalDays).round();
    final pagesPerDayStr = pagesPerDay.toStringAsFixed(1);

    final description =
        'Rencana ini menjadwalkan khatam dari $startPointText selama $totalDays hari. Target bacaan harian Anda adalah sekitar $pagesPerDayStr halaman per hari (~$versesPerDay ayat/hari).';

    return (
      description: description,
      pagesPerDay: pagesPerDay,
      versesPerDay: versesPerDay,
    );
  }
}

class _SurahPickerSheet extends StatefulWidget {
  final int initialSurahNumber;

  const _SurahPickerSheet({required this.initialSurahNumber});

  @override
  State<_SurahPickerSheet> createState() => _SurahPickerSheetState();
}

class _SurahPickerSheetState extends State<_SurahPickerSheet> {
  late final TextEditingController _searchController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final filteredSurahs = quranSurahs.where((surah) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase().trim();
      final matchNumber = surah.number.toString() == q;
      final matchName = surah.name.toLowerCase().contains(q);
      final matchTranslation = surah.translation.toLowerCase().contains(q);
      return matchNumber || matchName || matchTranslation;
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.edge,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pilih Surah Awal',
                          style: typography.heading.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                            fontSize: 18,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: colors.edgeSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              LucideIcons.x,
                              color: colors.ink,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (val) {
                        setState(() {
                          _query = val;
                        });
                      },
                      style: typography.body.copyWith(color: colors.ink),
                      decoration: InputDecoration(
                        hintText: 'Cari surah (mis: Al-Baqarah, 2)...',
                        hintStyle: typography.body.copyWith(
                          color: colors.faint,
                        ),
                        prefixIcon: Icon(
                          LucideIcons.search,
                          color: colors.muted,
                          size: 18,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  setState(() {
                                    _query = '';
                                  });
                                },
                                child: Icon(
                                  LucideIcons.x,
                                  color: colors.muted,
                                  size: 16,
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: colors.edgeSoft,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            QurafySpacing.radiusMd,
                          ),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: colors.edgeSoft, height: 1),
              Expanded(
                child: filteredSurahs.isEmpty
                    ? Center(
                        child: Text(
                          'Surah tidak ditemukan.',
                          style: typography.body.copyWith(color: colors.muted),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filteredSurahs.length,
                        separatorBuilder: (context, index) =>
                            Divider(color: colors.edgeSoft, height: 1),
                        itemBuilder: (context, index) {
                          final surah = filteredSurahs[index];
                          final isSelected =
                              surah.number == widget.initialSurahNumber;

                          return InkWell(
                            onTap: () => Navigator.pop(context, surah),
                            child: Container(
                              color: isSelected
                                  ? colors.accentSoft
                                  : Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? colors.accent
                                          : colors.edgeSoft,
                                      borderRadius: BorderRadius.circular(
                                        QurafySpacing.radiusSm,
                                      ),
                                    ),
                                    child: Text(
                                      '${surah.number}',
                                      style: typography.label.copyWith(
                                        color: isSelected
                                            ? colors.onAccent
                                            : colors.ink,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          surah.name,
                                          style: typography.body.copyWith(
                                            color: colors.ink,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${surah.translation} • ${surah.totalVerses} ayat',
                                          style: typography.caption.copyWith(
                                            color: colors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    surah.arabicName,
                                    style: typography.arabic.copyWith(
                                      fontSize: 18,
                                      color: isSelected
                                          ? colors.accent
                                          : colors.ink,
                                      height: 1.2,
                                    ),
                                    textDirection: TextDirection.rtl,
                                  ),
                                  if (isSelected) ...[
                                    const SizedBox(width: 10),
                                    Icon(
                                      LucideIcons.check,
                                      size: 18,
                                      color: colors.accent,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

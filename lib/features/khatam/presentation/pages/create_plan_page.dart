// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../../../../core/widgets/inputs/qf_date_field.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../domain/entities/reading_position.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../../domain/utils/khatam_plan_calculator.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../utils/date_picker_helper.dart';
import '../utils/plan_formatters.dart';

typedef StartMode = KhatamStartMode;

class CreatePlanPage extends StatelessWidget {
  final String? initialName;
  final KhatamPlanBloc khatamPlanBloc;

  const CreatePlanPage({
    super.key,
    required this.khatamPlanBloc,
    this.initialName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: khatamPlanBloc,
      child: _CreatePlanPageView(initialName: initialName),
    );
  }
}

class _CreatePlanPageView extends StatefulWidget {
  final String? initialName;

  const _CreatePlanPageView({this.initialName});

  @override
  State<_CreatePlanPageView> createState() => _CreatePlanPageViewState();
}

class _CreatePlanPageViewState extends State<_CreatePlanPageView> {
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

  bool _isSubmitting = false;

  SurahModel get _currentSurah =>
      quranSurahs[(_selectedSurah - 1).clamp(0, quranSurahs.length - 1)];

  @override
  void initState() {
    super.initState();
    final today = todayDate();

    // Nama bawaan mengikuti bulan berjalan supaya tidak lagi terpaku
    // "Ramadan Challenge" yang tidak relevan di luar Ramadan.
    _nameController = TextEditingController(
      text: widget.initialName ?? 'Target Khatam ${indoMonthName(today.month)}',
    );

    _startDate = today;
    _targetDays = planDurationPresets.first;
    _targetDate = targetDateForDays(_startDate, _targetDays);
    _selectedPresetDays = _targetDays;
    _startMode = StartMode.juz;
    _selectedJuz = 1;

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

  bool _isDateToday(DateTime dt) => isSameDate(dt, DateTime.now());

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
    final newPage = (_selectedPage + delta).clamp(
      1,
      KhatamPlanCalculator.defaultTotalPages,
    );
    setState(() {
      _selectedPage = newPage;
      _pageController.text = '$newPage';
    });
  }

  void _onPageFieldChanged(String val) {
    final parsed = int.tryParse(val);
    if (parsed != null) {
      final clamped = parsed.clamp(1, KhatamPlanCalculator.defaultTotalPages);
      setState(() {
        _selectedPage = clamped;
      });
    }
  }

  Future<void> _pickStartDate() async {
    final today = todayDate();
    final initial = _startDate.isBefore(today) ? today : _startDate;

    final picked = await pickPlanDate(
      context,
      initial: initial,
      first: today,
      last: today.add(const Duration(days: 365 * 2)),
    );

    if (picked != null) {
      setState(() {
        _startDate = DateTime(picked.year, picked.month, picked.day);
        _targetDate = targetDateForDays(_startDate, _targetDays);
      });
    }
  }

  void _selectPresetDays(int days) {
    setState(() {
      _selectedPresetDays = days;
      _targetDays = days;
      _targetDate = targetDateForDays(_startDate, days);
    });
  }

  Future<void> _pickTargetDate() async {
    final today = todayDate();
    final minDate = _startDate.isAfter(today) ? _startDate : today;
    final initial = _targetDate.isBefore(minDate) ? minDate : _targetDate;

    final picked = await pickPlanDate(
      context,
      initial: initial,
      first: minDate,
      last: minDate.add(const Duration(days: 365 * 3)),
    );

    if (picked != null) {
      final normalized = DateTime(picked.year, picked.month, picked.day);
      final days = inclusiveDayCount(_startDate, normalized).clamp(1, 3650);
      setState(() {
        _targetDate = normalized;
        _targetDays = days;
        _selectedPresetDays = planDurationPresets.contains(days) ? days : null;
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

  void _handleSubmitPlan() {
    final planName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Target Khatam ${indoMonthName(DateTime.now().month)}';

    final startDateStr = formatIsoDate(_startDate);
    final targetDateStr = formatIsoDate(_targetDate);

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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final totalDays = _targetDays <= 0 ? 1 : _targetDays;
    final summary = KhatamPlanCalculator.calculateSummary(
      startMode: _startMode,
      totalDays: totalDays,
      selectedJuz: _selectedJuz,
      selectedSurah: _selectedSurah,
      selectedVerse: _selectedVerse,
      selectedPage: _selectedPage,
    );

    return BlocListener<KhatamPlanBloc, KhatamPlanState>(
      listener: (context, state) {
        if (state is KhatamPlanLoaded) {
          if (_isSubmitting) {
            _isSubmitting = false;
            QfLoadingDialog.hide(context);
            Navigator.of(context).pop(true);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Target khatam baru berhasil dibuat.'),
              ),
            );
          }
        } else if (state is KhatamPlanError) {
          if (_isSubmitting) {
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
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: AppBar(
          backgroundColor: colors.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Target Khatam Baru',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 18.0,
              color: colors.ink,
            ),
          ),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(color: colors.edgeSoft, height: 1),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space6,
          ),
          children: [
            // 0. INTRO
            _buildIntroCard(colors, typography),
            const SizedBox(height: QurafySpacing.space6),

            // 1. NAMA PLAN
            _buildSectionLabel('NAMA PLAN', colors, typography),
            const SizedBox(height: QurafySpacing.space2),
            TextField(
              controller: _nameController,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Contoh: Khatam Sepanjang Tahun',
                hintStyle: typography.body.copyWith(color: colors.faint),
                counterText: '',
                filled: true,
                fillColor: colors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space3,
                  vertical: QurafySpacing.space3,
                ),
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
            const SizedBox(height: QurafySpacing.space6),

            // 2. TANGGAL MULAI
            _buildSectionLabel('TANGGAL MULAI', colors, typography),
            const SizedBox(height: QurafySpacing.space2),
            QfDateField(
              value: formatLongDate(_startDate),
              onTap: _pickStartDate,
              trailing: _isDateToday(_startDate)
                  ? const QfChip(
                      label: 'Hari Ini',
                      variant: QfChipVariant.completed,
                      shape: QfChipShape.square,
                    )
                  : null,
            ),
            const SizedBox(height: QurafySpacing.space6),

            // 3. MULAI DARI
            _buildSectionLabel('MULAI DARI', colors, typography),
            const SizedBox(height: QurafySpacing.space2),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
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
                    'Hal. ${KhatamPlanCalculator.getJuzStartPage(_selectedJuz)}',
                    style: typography.caption.copyWith(color: colors.faint),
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
                          color: isSelected ? colors.accent : colors.surface,
                          borderRadius: BorderRadius.circular(
                            QurafySpacing.radiusMd,
                          ),
                          border: Border.all(
                            color: isSelected ? colors.accent : colors.edge,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          '$juz',
                          style: typography.body.copyWith(
                            color: isSelected ? colors.onAccent : colors.ink,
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
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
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
                            fontSize: 12.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                          fontSize: 18.0,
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
                    canIncrement: _selectedVerse < _currentSurah.totalVerses,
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
                style: typography.caption.copyWith(color: colors.faint),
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
                    canIncrement:
                        _selectedPage < KhatamPlanCalculator.defaultTotalPages,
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
                'Halaman $_selectedPage dari ${KhatamPlanCalculator.defaultTotalPages} (Juz ${KhatamPlanCalculator.getJuzForPage(_selectedPage)})',
                style: typography.caption.copyWith(color: colors.faint),
              ),
            ],
            const SizedBox(height: QurafySpacing.space6),

            // 4. TARGET WAKTU
            _buildSectionLabel('TARGET WAKTU', colors, typography),
            const SizedBox(height: QurafySpacing.space2),
            Wrap(
              spacing: QurafySpacing.space2,
              runSpacing: QurafySpacing.space2,
              children: planDurationPresets.map((daysNum) {
                final isSelected = _selectedPresetDays == daysNum;
                return InkWell(
                  onTap: () => _selectPresetDays(daysNum),
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space4,
                      vertical: QurafySpacing.space3,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? colors.accentSoft : colors.surface,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusMd,
                      ),
                      border: Border.all(
                        color: isSelected ? colors.accent : colors.edge,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      '$daysNum Hari',
                      style: typography.body.copyWith(
                        color: isSelected ? colors.accent : colors.ink,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: QurafySpacing.space3),

            // Target Date Custom Picker
            QfDateField(
              value: 'Target selesai: ${formatLongDate(_targetDate)}',
              onTap: _pickTargetDate,
              trailing: QfChip(
                label: '$_targetDays hari',
                variant: QfChipVariant.neutral,
                shape: QfChipShape.square,
              ),
            ),
            const SizedBox(height: QurafySpacing.space6),

            // 5. RINGKASAN PLAN
            _buildSummaryCard(
              colors,
              typography,
              summary: summary,
              totalDays: totalDays,
            ),
            const SizedBox(height: QurafySpacing.space6),

            // Submit Button
            QfButton(
              label: 'Simpan',
              variant: QfButtonVariant.primary,
              size: QfButtonSize.lg,
              onPressed: _isSubmitting || _nameController.text.trim().isEmpty
                  ? null
                  : _handleSubmitPlan,
            ),
            const SizedBox(height: QurafySpacing.space6),
          ],
        ),
      ),
    );
  }

  /// Kartu pengantar singkat: menggantikan deretan label section yang panjang
  /// tanpa memberi tahu apa yang akan terjadi setelah menekan Simpan.
  Widget _buildIntroCard(QurafyColors colors, QurafyTypography typography) {
    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(
          color: colors.accent.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.compass, size: 20, color: colors.accent),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Text(
              'Tentukan titik mulai dan tanggal target, sisanya kami susun '
              'jadi jadwal harian yang realistis.',
              style: typography.body.copyWith(
                color: colors.body,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Ringkasan target sebagai kartu terang yang tenang (bukan kartu gelap),
  /// konsisten dengan kartu statistik di layar lain.
  Widget _buildSummaryCard(
    QurafyColors colors,
    QurafyTypography typography, {
    required KhatamPlanSummaryResult summary,
    required int totalDays,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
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
                'RINGKASAN',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                ),
              ),
              QfChip(
                label: '$totalDays hari',
                variant: QfChipVariant.completed,
                shape: QfChipShape.square,
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            formatLongDate(_targetDate),
            style: typography.fontVoice.copyWith(
              fontSize: 26.0,
              fontWeight: FontWeight.bold,
              color: colors.ink,
              height: 1.1,
            ),
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            'Perkiraan tanggal selesai',
            style: typography.caption.copyWith(color: colors.muted),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Divider(color: colors.edgeSoft, height: 1),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            children: [
              Expanded(
                child: _buildSummaryMetric(
                  colors,
                  typography,
                  label: 'TARGET HARIAN',
                  value:
                      '~${summary.pagesPerDay > 0 ? summary.pagesPerDay.ceil() : 1} hal',
                ),
              ),
              Container(width: 1, height: 32, color: colors.edgeSoft),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: QurafySpacing.space4),
                  child: _buildSummaryMetric(
                    colors,
                    typography,
                    label: 'DIMULAI',
                    value: formatShortDate(_startDate),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            summary.description,
            style: typography.caption.copyWith(
              color: colors.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMetric(
    QurafyColors colors,
    QurafyTypography typography, {
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: QurafySpacing.space1),
        Text(
          value,
          style: typography.body.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 14.0,
          ),
        ),
      ],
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
                        Text(
                          'Pilih Surah Awal',
                          style: typography.heading.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                          ),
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
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  style: typography.body.copyWith(color: colors.ink),
                  decoration: InputDecoration(
                    hintText: 'Cari surah (nama, nomor)...',
                    hintStyle: typography.body.copyWith(color: colors.faint),
                    prefixIcon: Icon(
                      LucideIcons.search,
                      size: 18,
                      color: colors.muted,
                    ),
                    filled: true,
                    fillColor: colors.edgeSoft,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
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
              ),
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
                                        fontSize: 12.0,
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
                                      fontSize: 18.0,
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

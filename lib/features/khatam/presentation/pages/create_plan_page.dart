// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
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

    // Field nama mulai kosong: user yang memilih namanya. Hint di field jadi
    // contoh referensi, bukan isian otomatis yang terasa dibuat mesin.
    _nameController = TextEditingController(text: widget.initialName ?? '');

    _startDate = today;
    _targetDays = planDurationPresets.first;
    _targetDate = targetDateForDays(_startDate, _targetDays);
    // Tidak ada pill durasi yang terpilih saat halaman dibuka; user memilih
    // sendiri. _targetDays tetap terisi sebagai nilai internal untuk ringkasan.
    _selectedPresetDays = null;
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
        backgroundColor: colors.paper,
        appBar: AppBar(
          backgroundColor: colors.paper,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Rencana Baru',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 17.0,
              color: colors.ink,
            ),
          ),
          centerTitle: false,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space2,
            QurafySpacing.space4,
            QurafySpacing.space8,
          ),
          children: [
            // 1. NAMA RENCANA
            _buildFieldLabel('Nama rencana', colors, typography),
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
                hintText: 'Misal: Khatam Ramadan 1447',
                hintStyle: typography.body.copyWith(color: colors.faint),
                counterText: '',
                filled: true,
                fillColor: colors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: 16,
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
                  borderSide: BorderSide(color: colors.accent, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space8),

            // 2. MULAI MEMBACA
            _buildFieldLabel('Mulai membaca', colors, typography),
            const SizedBox(height: QurafySpacing.space2),
            QfDateField(
              value: formatLongDate(_startDate),
              onTap: _pickStartDate,
              trailing: _isDateToday(_startDate)
                  ? const QfChip(
                      label: 'Hari ini',
                      variant: QfChipVariant.completed,
                      shape: QfChipShape.square,
                    )
                  : null,
            ),
            const SizedBox(height: QurafySpacing.space6),

            // 3. TARGET SELESAI — diletakkan tepat setelah mulai membaca supaya
            //    dua tanggal ini terbaca sebagai satu keputusan: "rentang".
            _buildFieldLabel('Target selesai', colors, typography),
            const SizedBox(height: QurafySpacing.space2),
            QfDateField(
              value: formatLongDate(_targetDate),
              onTap: _pickTargetDate,
              trailing: QfChip(
                label: '$_targetDays hari',
                variant: QfChipVariant.neutral,
                shape: QfChipShape.square,
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),

            // Pill durasi mengisi tanggal target secara instan, jadi ia bagian
            // dari blok tanggal, bukan blok ringkasan.
            Wrap(
              spacing: QurafySpacing.space2,
              runSpacing: QurafySpacing.space2,
              children: [
                ...planDurationPresets.map(
                  (daysNum) => _buildDurationPill(
                    label: '$daysNum hari',
                    isSelected: _selectedPresetDays == daysNum,
                    onTap: () => _selectPresetDays(daysNum),
                    colors: colors,
                    typography: typography,
                  ),
                ),
                _buildDurationPill(
                  label: 'Atur sendiri',
                  isSelected: _selectedPresetDays == null,
                  onTap: _pickTargetDate,
                  colors: colors,
                  typography: typography,
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space8),

            // 4. TITIK AWAL BACAAN
            _buildFieldLabel('Titik awal bacaan', colors, typography),
            const SizedBox(height: QurafySpacing.space2),
            _buildStartModeTabs(colors, typography),
            const SizedBox(height: 14),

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
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.accentSoft
                              : colors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? colors.accent : colors.edgeSoft,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          '$juz',
                          style: typography.body.copyWith(
                            color: isSelected ? colors.accent : colors.ink,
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
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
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
            const SizedBox(height: QurafySpacing.space8),

            // 5. RINGKASAN RENCANA — hasil dari semua isian di atas, gelap
            //    sebagai satu-satunya massa berat di layar. Isinya murni
            //    informasi, ditutup dengan CTA.
            _buildPlanSurfaceCard(
              colors,
              typography,
              summary: summary,
              totalDays: totalDays,
            ),
          ],
        ),
      ),
    );
  }

  /// Satu-satunya massa gelap di layar: ringkasan hidup, pilihan durasi, dan
  /// CTA menyatu dalam satu bidang.
  ///
  /// Dipisah dari isian terang di atasnya supaya hierarki terbaca sekali
  /// lihat: isian = tenang, keputusan akhir = gelap dan tegas.
  Widget _buildPlanSurfaceCard(
    QurafyColors colors,
    QurafyTypography typography, {
    required KhatamPlanSummaryResult summary,
    required int totalDays,
  }) {
    final pagesPerDay = summary.pagesPerDay > 0
        ? summary.pagesPerDay.ceil()
        : 1;
    final canSubmit = _nameController.text.trim().isNotEmpty && !_isSubmitting;

    return QfPlanSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'RENCANA KHATAM',
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontWeight: FontWeight.bold,
                    fontSize: 10.5,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  formatShortDate(_targetDate),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$totalDays',
                style: typography.fontVoice.copyWith(
                  color: Colors.white,
                  fontSize: 34.0,
                  fontWeight: FontWeight.bold,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'hari',
                style: typography.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                  fontSize: 15.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatShortDate(_startDate)} → ${formatShortDate(_targetDate)}',
            style: typography.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13.0,
            ),
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.10)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildSurfaceMetric(
                  typography,
                  label: 'PER HARI',
                  value: '~$pagesPerDay hal',
                ),
              ),
              Expanded(
                child: _buildSurfaceMetric(
                  typography,
                  label: 'HALAMAN',
                  value: '${KhatamPlanCalculator.defaultTotalPages}',
                ),
              ),
              Expanded(
                child: _buildSurfaceMetric(
                  typography,
                  label: 'JUZ',
                  value: '$_selectedJuz',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: canSubmit ? _handleSubmitPlan : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                disabledBackgroundColor: Colors.white.withValues(alpha: 0.14),
                disabledForegroundColor: Colors.white.withValues(alpha: 0.4),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Buat Rencana Khatam',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Pill durasi di area terang: terpilih memakai aksen, lainnya netral.
  Widget _buildDurationPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(
            color: isSelected ? colors.accent : colors.edgeSoft,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: typography.caption.copyWith(
            color: isSelected ? colors.accent : colors.ink,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  Widget _buildSurfaceMetric(
    QurafyTypography typography, {
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: typography.body.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13.0,
          ),
        ),
      ],
    );
  }

  /// Label field tenang: sentence-case, bukan uppercase ber-tracking.
  ///
  /// Huruf besar ber-tracking adalah ciri default AI; kalimat biasa lebih
  /// manusiawi dan tidak berteriak pada pengguna.
  Widget _buildFieldLabel(
    String label,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Text(
      label,
      style: typography.label.copyWith(
        color: colors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 14.0,
      ),
    );
  }

  /// Tiga pilihan titik awal bacaan sebagai tab dengan indikator meluncur.
  ///
  /// Mengikuti pola `AnalyticsPeriodTabs` / `_SmoothSliderTabs`: satu bar
  /// `edgeSoft` beradius pill, dengan blok `surface` yang meluncur halus ke
  /// kolom terpilih lewat `AnimatedAlign` (bukan tiga kotak terpisah).
  Widget _buildStartModeTabs(QurafyColors colors, QurafyTypography typography) {
    const modes = [StartMode.juz, StartMode.surahAyat, StartMode.halaman];
    const labels = ['Juz', 'Surah:Ayat', 'Halaman'];
    final currentIndex = modes.indexOf(_startMode);

    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / labels.length;
          final alignX = labels.length == 1
              ? 0.0
              : (currentIndex / (labels.length - 1)) * 2 - 1;

          return Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(alignX, 0.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOutCubic,
                child: Container(
                  width: tabWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    border: Border.all(color: colors.edge, width: 1),
                  ),
                ),
              ),
              Row(
                children: List.generate(labels.length, (index) {
                  final isSelected = index == currentIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setState(() {
                          _startMode = modes[index];
                        });
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: typography.label.copyWith(
                            fontSize: 12.0,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected ? colors.ink : colors.muted,
                          ),
                          child: Text(labels[index], maxLines: 1),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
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
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.edgeSoft, width: 1),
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
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.edgeSoft, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.edgeSoft, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: colors.accent, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: canIncrement ? onIncrement : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.edgeSoft, width: 1),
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

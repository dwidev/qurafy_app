// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../../../core/widgets/inputs/qf_field_surface.dart';
import '../../../../core/widgets/inputs/qf_surah_inline_picker.dart';
import '../../../../core/widgets/inputs/qf_date_field.dart';
import '../../../../core/widgets/inputs/qf_number_badge.dart';
import '../../../../core/widgets/inputs/qf_stepper_row.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../haid/presentation/bloc/haid_cubit.dart';
import '../../../quran/domain/entities/position.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../../domain/utils/khatam_plan_calculator.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../utils/date_picker_helper.dart';
import '../utils/khatam_plan_templates.dart';
import '../utils/plan_formatters.dart';

typedef StartMode = KhatamStartMode;

class CreatePlanPage extends StatelessWidget {
  final String? initialName;

  /// Durasi (hari) yang mengisi awal tanggal target — dioper saat pengguna
  /// memilih **template** di layar kosong. `null` berarti tak ada template:
  /// form memakai durasi bawaan.
  final int? initialDurationDays;

  /// Bloc milik pemanggil, dikirim lewat `extra` oleh
  /// [AppNavigator.openCreatePlan].
  ///
  /// Wajib: halaman ini selalu dibuka lewat `openCreatePlan` dari layar di
  /// bawah shell yang menyediakan [KhatamPlanBloc]. Tidak dibuatkan cadangan
  /// dari DI agar halaman tak diam-diam memakai instance lepas — itu membuat
  /// langganan realtime menumpuk dan plan overview dimuat berkali-kali.
  final KhatamPlanBloc khatamPlanBloc;

  const CreatePlanPage({
    super.key,
    required this.khatamPlanBloc,
    this.initialName,
    this.initialDurationDays,
  });

  @override
  Widget build(BuildContext context) {
    DateTime? haidSuggestedStart;
    try {
      final haidState = context.read<HaidCubit?>()?.state;
      if (haidState != null && haidState.isActive) {
        final today = todayDate();
        final end = haidState.estimatedEnd ?? today;
        final afterEnd = DateTime(
          end.year,
          end.month,
          end.day,
        ).add(const Duration(days: 1));
        final tomorrow = today.add(const Duration(days: 1));
        haidSuggestedStart = afterEnd.isBefore(tomorrow)
            ? tomorrow
            : afterEnd;
      }
    } catch (_) {}

    return BlocProvider.value(
      value: khatamPlanBloc,
      child: _CreatePlanPageView(
        initialName: initialName,
        initialDurationDays: initialDurationDays,
        haidSuggestedStart: haidSuggestedStart,
      ),
    );
  }
}

class _CreatePlanPageView extends StatefulWidget {
  final String? initialName;
  final int? initialDurationDays;

  /// Rekomendasi tanggal mulai bila user sedang haid: setelah perkiraan haid
  /// selesai. `null` saat tidak haid.
  final DateTime? haidSuggestedStart;

  const _CreatePlanPageView({
    this.initialName,
    this.initialDurationDays,
    this.haidSuggestedStart,
  });

  @override
  State<_CreatePlanPageView> createState() => _CreatePlanPageViewState();
}

class _CreatePlanPageViewState extends State<_CreatePlanPageView> {
  late final TextEditingController _nameController;
  late final TextEditingController _verseController;
  late final TextEditingController _pageController;
  late final ScrollController _juzScrollController;
  final ScrollController _pageScrollController = ScrollController();
  final FocusNode _nameFocusNode = FocusNode();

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
  bool _showNameError = false;

  SurahModel get _currentSurah =>
      quranSurahs[(_selectedSurah - 1).clamp(0, quranSurahs.length - 1)];

  @override
  void initState() {
    super.initState();
    final today = todayDate();

    // Field nama mulai kosong: user yang memilih namanya. Hint di field jadi
    // contoh referensi, bukan isian otomatis yang terasa dibuat mesin.
    _nameController = TextEditingController(text: widget.initialName ?? '');

    _startDate = widget.haidSuggestedStart ?? today;
    _targetDays = planDurationPresets.first;
    _targetDate = targetDateForDays(_startDate, _targetDays);
    // Tidak ada pill durasi yang terpilih saat halaman dibuka; user memilih
    // sendiri. _targetDays tetap terisi sebagai nilai internal untuk ringkasan.
    _selectedPresetDays = null;

    // Template dari layar kosong (bila ada) menetapkan durasi awal. Logikanya
    // sengaja sama persis dengan `_pickTargetDate`: durasi yang bukan preset
    // (mis. template 45/365 hari) tidak memilih pill mana pun, melainkan jatuh
    // ke "Atur sendiri" — supaya tidak ada pill yang tampak terpilih padahal
    // angkanya berbeda.
    final initialDuration = widget.initialDurationDays;
    if (initialDuration != null) {
      final days = initialDuration.clamp(1, 3650);
      _targetDays = days;
      _targetDate = targetDateForDays(_startDate, days);
      _selectedPresetDays = planDurationPresets.contains(days) ? days : null;
    }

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
    _pageScrollController.dispose();
    _nameFocusNode.dispose();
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

  /// Mengisi nama saran, durasi target, dan mereset titik awal ke Juz 1 sesuai
  /// aturan [KhatamPlanTemplate] tanpa langsung men-submit form.
  void _applyTemplate(KhatamPlanTemplate template) {
    setState(() {
      _nameController.text = template.localizedSuggestedName(context);
      _showNameError = false;
      _targetDays = template.durationDays;
      _targetDate = targetDateForDays(_startDate, template.durationDays);
      _selectedPresetDays = planDurationPresets.contains(template.durationDays)
          ? template.durationDays
          : null;
      _startMode = StartMode.juz;
      _selectedJuz = 1;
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

  Future<void> _showConflictDialog() {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          l10n.khatamConflictTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          l10n.khatamConflictMessage,
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              l10n.commonUnderstood,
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
    final planName = _nameController.text.trim();
    if (planName.isEmpty) {
      setState(() {
        _showNameError = true;
      });
      if (_pageScrollController.hasClients) {
        _pageScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      _nameFocusNode.requestFocus();
      return;
    }

    final startDateStr = formatIsoDate(_startDate);
    final targetDateStr = formatIsoDate(_targetDate);

    Position startPos;
    switch (_startMode) {
      case StartMode.juz:
        startPos = Position(
          juz: _selectedJuz,
          page: 0,
          surah: 0,
          verse: 0,
          surahNameId: '',
          surahNameArabic: '',
        );
        break;
      case StartMode.surahAyat:
        startPos = Position(
          surah: _selectedSurah,
          verse: _selectedVerse,
          page: 0,
          juz: 0,
          surahNameId: _currentSurah.name,
          surahNameArabic: _currentSurah.arabicName,
        );
        break;
      case StartMode.halaman:
        startPos = Position(
          page: _selectedPage,
          surah: 0,
          verse: 0,
          juz: 0,
          surahNameId: '',
          surahNameArabic: '',
        );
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
        language: context.read<LocaleCubit>().state.code,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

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
            QfSnackBar.success(context, l10n.khatamCreateSuccess);
          }
        } else if (state is KhatamPlanError) {
          if (_isSubmitting) {
            _isSubmitting = false;
            QfLoadingDialog.hide(context);

            final isConflict = state.code == 'KHATAM_PLAN_ALREADY_ACTIVE';

            if (isConflict) {
              _showConflictDialog();
            } else {
              QfSnackBar.error(context, state.message);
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
          automaticallyImplyLeading: false,
          leading: IconButton(
            icon: Icon(LucideIcons.chevronLeft, color: colors.ink, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
          titleSpacing: 0,
          title: Text(
            l10n.khatamCreateTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w500,
              fontSize: 18.0,
            ),
          ),
        ),
        body: ListView(
          controller: _pageScrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          children: [
            Text(
              l10n.khatamCreateHeadline,
              style: typography.heading.copyWith(
                color: colors.ink,
                fontSize: 22.0,
                fontWeight: FontWeight.w600,
                height: 1.25,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              l10n.khatamCreateSubtitle,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            if (widget.haidSuggestedStart != null) ...[
              const SizedBox(height: QurafySpacing.space4),
              Container(
                key: const ValueKey('khatam_create_haid_notice'),
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    colors.accent.withValues(alpha: 0.07),
                    colors.surface,
                  ),
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      LucideIcons.droplet,
                      size: 16.0,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Text(
                        l10n.khatamCreateHaidNotice(
                          formatLocalizedLongDate(
                            context,
                            widget.haidSuggestedStart!,
                          ),
                        ),
                        style: typography.body.copyWith(
                          color: colors.body,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: QurafySpacing.space5),

            _PlanTemplateStrip(
              selectedDurationDays: _targetDays,
              currentName: _nameController.text,
              startMode: _startMode,
              selectedJuz: _selectedJuz,
              onPick: _applyTemplate,
            ),

            const SizedBox(height: QurafySpacing.space4),

            QfFormCard(
              title: l10n.khatamCreateDetailsSection,
              children: [
                QfTextField(
                  controller: _nameController,
                  focusNode: _nameFocusNode,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  isError: _showNameError,
                  onChanged: (val) {
                    if (_showNameError && val.trim().isNotEmpty) {
                      setState(() {
                        _showNameError = false;
                      });
                    } else {
                      setState(() {});
                    }
                  },
                  hint: l10n.khatamCreateNameHint,
                ),
                if (_showNameError) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.alertCircle,
                        size: 13.5,
                        color: colors.danger,
                      ),
                      const SizedBox(width: 6.0),
                      Expanded(
                        child: Text(
                          l10n.khatamCreateNameRequired,
                          style: typography.caption.copyWith(
                            color: colors.danger,
                            fontSize: 12.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const QfCardDivider(),

                Row(
                  children: [
                    Expanded(
                      child: QfDateField(
                        label: l10n.khatamCreateStartDateLabel,
                        value: formatLocalizedLongDate(context, _startDate),
                        isToday: _isDateToday(_startDate),
                        onTap: _pickStartDate,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: QfDateField(
                        label: l10n.khatamCreateTargetDateLabel,
                        value: formatLocalizedLongDate(context, _targetDate),
                        trailing: l10n.khatamDaysCount(_targetDays),
                        onTap: _pickTargetDate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),

                Wrap(
                  spacing: QurafySpacing.space2,
                  runSpacing: QurafySpacing.space2,
                  children: [
                    ...planDurationPresets.map(
                      (daysNum) => QfPill(
                        label: l10n.khatamDaysCount(daysNum),
                        isSelected: _selectedPresetDays == daysNum,
                        onTap: () => _selectPresetDays(daysNum),
                      ),
                    ),
                    QfPill(
                      label: l10n.khatamCreateCustomDuration,
                      isSelected: _selectedPresetDays == null,
                      onTap: _pickTargetDate,
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: QurafySpacing.space4),

            QfFormCard(
              title: l10n.khatamCreateStartPointSection,
              children: [
                QfSegmentedTabs(
                  labels: [
                    l10n.khatamStartModeJuz,
                    l10n.khatamStartModeSurahVerse,
                    l10n.khatamStartModePage,
                  ],
                  selectedIndex: _startMode.index,
                  onChanged: (index) =>
                      setState(() => _startMode = StartMode.values[index]),
                ),
                const SizedBox(height: QurafySpacing.space3),

                if (_startMode == StartMode.juz) ...[
                  _RangeHint(
                    icon: LucideIcons.bookOpen,
                    text: l10n.khatamCreateStartJuzHint(
                      _selectedJuz,
                      KhatamPlanCalculator.getJuzStartPage(_selectedJuz),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),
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
                        return _JuzChip(
                          juz: juz,
                          isSelected: isSelected,
                          onTap: () => _selectJuz(juz),
                        );
                      },
                    ),
                  ),
                ] else if (_startMode == StartMode.surahAyat) ...[
                  QfSurahInlinePicker(
                    selected: _currentSurah,
                    onSelected: (surah) => _selectSurah(surah.number),
                    subtitle: l10n.khatamCreateSurahSubtitle(
                      _currentSurah.translation,
                      _currentSurah.totalVerses,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  QfStepperRow(
                    label: l10n.khatamCreateVerseLabel,
                    helper: l10n.khatamCreateVerseHelper(
                      _currentSurah.totalVerses,
                      _currentSurah.name,
                    ),
                    controller: _verseController,
                    canDecrement: _selectedVerse > 1,
                    canIncrement: _selectedVerse < _currentSurah.totalVerses,
                    onDecrement: () => _changeVerse(-1),
                    onIncrement: () => _changeVerse(1),
                    onChanged: _onVerseFieldChanged,
                  ),
                ] else if (_startMode == StartMode.halaman) ...[
                  _RangeHint(
                    icon: LucideIcons.fileText,
                    text: l10n.khatamCreateStartPageHint(
                      _selectedPage,
                      KhatamPlanCalculator.defaultTotalPages,
                      KhatamPlanCalculator.getJuzForPage(_selectedPage),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  QfStepperRow(
                    label: l10n.khatamCreatePageLabel,
                    helper: l10n.khatamCreatePageHelper(
                      KhatamPlanCalculator.defaultTotalPages,
                    ),
                    controller: _pageController,
                    canDecrement: _selectedPage > 1,
                    canIncrement:
                        _selectedPage < KhatamPlanCalculator.defaultTotalPages,
                    onDecrement: () => _changePage(-1),
                    onIncrement: () => _changePage(1),
                    onChanged: _onPageFieldChanged,
                  ),
                ],
              ],
            ),

            const SizedBox(height: QurafySpacing.space4),

            QfFormCard(
              title: l10n.khatamCreateSummarySection,
              children: [
                _SummaryRow(
                  label: l10n.khatamCreateSummaryPlanName,
                  value: _nameController.text.trim().isEmpty
                      ? l10n.khatamCreateSummaryNotSet
                      : _nameController.text.trim(),
                ),
                const SizedBox(height: QurafySpacing.space3),
                _SummaryRow(
                  label: l10n.khatamCreateSummaryRange,
                  value:
                      '${formatLocalizedShortDate(context, _startDate)} → '
                      '${formatLocalizedShortDate(context, _targetDate)}',
                ),
                const SizedBox(height: QurafySpacing.space3),
                _SummaryRow(
                  label: l10n.khatamCreateSummaryDuration,
                  value: l10n.khatamDaysCount(totalDays),
                ),
                const SizedBox(height: QurafySpacing.space3),
                _SummaryRow(
                  label: l10n.khatamCreateSummaryPerDay,
                  value: l10n.khatamApproxPagesShort(
                    summary.pagesPerDay > 0 ? summary.pagesPerDay.ceil() : 1,
                  ),
                ),
                const QfCardDivider(),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMetric(
                        label: l10n.khatamMetricPagesUpper,
                        value: '${KhatamPlanCalculator.defaultTotalPages}',
                      ),
                    ),
                    Expanded(
                      child: _SummaryMetric(
                        label: l10n.khatamMetricStartJuzUpper,
                        value: '$_selectedJuz',
                      ),
                    ),
                    Expanded(
                      child: _SummaryMetric(
                        label: l10n.khatamMetricDurationUpper,
                        value: l10n.khatamDaysCount(totalDays),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: QurafySpacing.space6),
            QfButton(
              onPressed: _isSubmitting ? null : _handleSubmitPlan,
              variant: QfButtonVariant.dark,
              size: QfButtonSize.lg,
              label: _isSubmitting
                  ? l10n.khatamSaving
                  : l10n.khatamCreateSubmitCta,
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// Keterangan tenang untuk isi mode terpilih.
class _RangeHint extends StatelessWidget {
  final IconData icon;
  final String text;

  const _RangeHint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: 12.0,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Text(
              text,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu kotak angka Juz di deret horizontal.
///
/// Memakai [QfNumberBadge] — bahasa yang sama dengan badge nomor surah — jadi
/// "Juz 12" di deret ini dan "Surah 12" di picker tidak lagi memakai dua gaya
/// berbeda.
class _JuzChip extends StatelessWidget {
  final int juz;
  final bool isSelected;
  final VoidCallback onTap;

  const _JuzChip({
    required this.juz,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: QfNumberBadge(
        label: '$juz',
        size: 44.0,
        radius: 12.0,
        isSelected: isSelected,
        fontSize: 14.0,
      ),
    );
  }
}

/// Satu baris ringkasan: label tenang di kiri, nilai tebal di kanan.
class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104.0,
          child: Text(
            label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Metrik ringkas di dalam kartu ringkasan.
class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3.0),
        Text(
          value,
          // Angka metrik dibaca sebagai nilai isian — ukuran & warna `ink`
          // sudah cukup menonjol tanpa bobot tebal.
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w500,
            fontSize: 13.0,
          ),
        ),
      ],
    );
  }
}

/// Bilah horizontal pintasan template rencana khatam.
///
/// Diletakkan langsung di atas `paper` tanpa kartu pembungkus dan tanpa toggle
/// lipat: lima pilihan mengalir ke samping (meluber ke tepi layar) agar
/// pengguna bisa langsung melirik dan mengetuk salah satunya tanpa memakan
/// tinggi layar. Satu ubin dianggap aktif hanya bila nama rencana, durasi, dan
/// titik awalnya benar-benar cocok dengan isi template tersebut.
class _PlanTemplateStrip extends StatelessWidget {
  final int selectedDurationDays;
  final String currentName;
  final StartMode startMode;
  final int selectedJuz;
  final ValueChanged<KhatamPlanTemplate> onPick;

  const _PlanTemplateStrip({
    required this.selectedDurationDays,
    required this.currentName,
    required this.startMode,
    required this.selectedJuz,
    required this.onPick,
  });

  bool _matches(BuildContext context, KhatamPlanTemplate template) {
    final trimmed = currentName.trim();
    return (trimmed == template.localizedSuggestedName(context) ||
            trimmed == template.suggestedName) &&
        selectedDurationDays == template.durationDays &&
        startMode == StartMode.juz &&
        selectedJuz == 1;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.khatamStartFromTemplate,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              for (var i = 0; i < KhatamPlanTemplate.all.length; i++) ...[
                if (i > 0) const SizedBox(width: QurafySpacing.space2),
                _PlanTemplateTile(
                  template: KhatamPlanTemplate.all[i],
                  isSelected: _matches(context, KhatamPlanTemplate.all[i]),
                  onTap: () => onPick(KhatamPlanTemplate.all[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Satu ubin template ringkas dua baris: judul di atas, durasi & porsi harian
/// di bawah. Memakai nada terpilih yang sama halusnya dengan [QfPill]: gradasi
/// pucat ke `surface`, titik kecil sebagai penanda aktif, dan teks tetap netral
/// agar ubin tidak berubah menjadi blok hijau pekat.
class _PlanTemplateTile extends StatelessWidget {
  final KhatamPlanTemplate template;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlanTemplateTile({
    required this.template,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final titleText = template.localizedTitle(context);
    final subtitleText = template.localizedSubtitle(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$titleText, $subtitleText',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12.0),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected ? null : colors.surface,
            gradient: isSelected
                ? QfFieldSurface.selectedGradientOf(context)
                : null,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: isSelected
                  ? colors.accent.withValues(alpha: isDark ? 0.18 : 0.14)
                  : colors.edgeSoft,
              width: 1.0,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 10.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          width: isSelected ? 5.0 : 0.0,
                          height: 5.0,
                          margin: EdgeInsets.only(
                            right: isSelected ? 6.0 : 0.0,
                          ),
                          decoration: BoxDecoration(
                            color: colors.accent.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          titleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.copyWith(
                            color: isSelected
                                ? colors.ink
                                : colors.ink.withValues(alpha: 0.88),
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

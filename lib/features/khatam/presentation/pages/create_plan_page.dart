// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/inputs/qf_surah_inline_picker.dart';
import '../../../../core/widgets/nav/qf_tab_bar.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/reading_position.dart';
import '../../domain/repositories/khatam_repository.dart';
import '../../domain/utils/khatam_plan_calculator.dart';
import '../bloc/khatam_plan/khatam_plan_bloc.dart';
import '../bloc/khatam_plan/khatam_plan_event.dart';
import '../bloc/khatam_plan/khatam_plan_state.dart';
import '../utils/date_picker_helper.dart';
import '../utils/plan_formatters.dart';

typedef StartMode = KhatamStartMode;

/// Warna error tegas untuk form ini.
///
/// Palet `QurafyColors.miss` terlalu pucat untuk border/teks (merah 10%),
/// sehingga pesan validasi nyaris tak terlihat. Dua nada solid ini dipakai
/// khusus agar error jelas terbaca, apa pun temanya.
const Color _errorBorder = Color(0xFFDC2626);
const Color _errorFill = Color(0xFFFEF2F2);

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
    return BlocProvider.value(
      value: khatamPlanBloc,
      child: _CreatePlanPageView(
        initialName: initialName,
        initialDurationDays: initialDurationDays,
      ),
    );
  }
}

class _CreatePlanPageView extends StatefulWidget {
  final String? initialName;
  final int? initialDurationDays;

  const _CreatePlanPageView({this.initialName, this.initialDurationDays});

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
    final planName = _nameController.text.trim();
    // Nama plan tidak lagi dibuatkan otomatis — kalau kosong, jangan kirim apa
    // pun. Pengguna yang menentukan namanya sendiri.
    if (planName.isEmpty) return;

    final startDateStr = formatIsoDate(_startDate);
    final targetDateStr = formatIsoDate(_targetDate);

    ReadingPosition startPos;
    switch (_startMode) {
      case StartMode.juz:
        startPos = ReadingPosition(
          juz: _selectedJuz,
          page: 0,
          surah: 0,
          verse: 0,
          surahNameId: '',
          surahNameArabic: '',
        );
        break;
      case StartMode.surahAyat:
        startPos = ReadingPosition(
          surah: _selectedSurah,
          verse: _selectedVerse,
          page: 0,
          juz: 0,
          surahNameId: _currentSurah.name,
          surahNameArabic: _currentSurah.arabicName,
        );
        break;
      case StartMode.halaman:
        startPos = ReadingPosition(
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
            QfSnackBar.success(context, 'Target khatam baru berhasil dibuat.');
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
            'Rencana Baru',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 18.0,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          children: [
            // Judul + satu kalimat pengantar — tanpa blok hero: form tenang.
            Text(
              'Tentukan langkah khatammu',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontSize: 22.0,
                fontWeight: FontWeight.w700,
                height: 1.25,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              'Pilih nama, rentang tanggal, dan titik awal bacaan. Porsi harian '
              'dihitung otomatis untukmu.',
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),

            // ── Kartu 1: Detail rencana ──────────────────────────────────
            _FormCard(
              title: 'Detail rencana',
              children: [
                TextField(
                  controller: _nameController,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                  ),
                  decoration: _inputDecoration(
                    colors,
                    hint: 'Nama rencana, mis. Khatam Ramadan 1447',
                  ),
                ),

                const _CardDivider(),

                // Rentang tanggal — mulai & selesai berdampingan.
                Row(
                  children: [
                    Expanded(
                      child: _DateField(
                        label: 'Mulai membaca',
                        value: formatLongDate(_startDate),
                        isToday: _isDateToday(_startDate),
                        onTap: _pickStartDate,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: _DateField(
                        label: 'Target selesai',
                        value: formatLongDate(_targetDate),
                        trailing: '$_targetDays hari',
                        onTap: _pickTargetDate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),

                // Pill durasi mengisi tanggal target secara instan — bagian
                // dari blok tanggal, bukan blok ringkasan.
                Wrap(
                  spacing: QurafySpacing.space2,
                  runSpacing: QurafySpacing.space2,
                  children: [
                    ...planDurationPresets.map(
                      (daysNum) => _DurationPill(
                        label: '$daysNum hari',
                        isSelected: _selectedPresetDays == daysNum,
                        onTap: () => _selectPresetDays(daysNum),
                      ),
                    ),
                    _DurationPill(
                      label: 'Atur sendiri',
                      isSelected: _selectedPresetDays == null,
                      onTap: _pickTargetDate,
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: QurafySpacing.space4),

            // ── Kartu 2: Titik awal bacaan ───────────────────────────────
            _FormCard(
              title: 'Titik awal bacaan',
              children: [
                // Tab bar pil — seragam dengan layar Buat Khatam Bareng.
                QfTabBar(
                  labels: const ['Juz', 'Surah:Ayat', 'Halaman'],
                  selectedIndex: _startMode.index,
                  onChanged: (index) =>
                      setState(() => _startMode = StartMode.values[index]),
                ),
                const SizedBox(height: QurafySpacing.space3),

                // Isi menyesuaikan bentuk terpilih — langsung terlihat.
                if (_startMode == StartMode.juz) ...[
                  _RangeHint(
                    icon: LucideIcons.bookOpen,
                    text:
                        'Mulai dari Juz $_selectedJuz '
                        '(Hal. ${KhatamPlanCalculator.getJuzStartPage(_selectedJuz)}).',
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
                    subtitle:
                        '${_currentSurah.translation} • '
                        '${_currentSurah.totalVerses} ayat',
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  _StepperRow(
                    label: 'Ayat ke-',
                    helper:
                        'Maksimal ${_currentSurah.totalVerses} ayat untuk '
                        'Surah ${_currentSurah.name}',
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
                    text:
                        'Halaman $_selectedPage dari '
                        '${KhatamPlanCalculator.defaultTotalPages} '
                        '(Juz ${KhatamPlanCalculator.getJuzForPage(_selectedPage)}).',
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  _StepperRow(
                    label: 'Nomor halaman',
                    helper:
                        'Rentang 1–${KhatamPlanCalculator.defaultTotalPages} '
                        'halaman.',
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

            // ── Kartu 3: Ringkasan ───────────────────────────────────────
            _FormCard(
              title: 'Ringkasan',
              children: [
                _SummaryRow(
                  label: 'Nama plan',
                  value: _nameController.text.trim().isEmpty
                      ? 'Belum diisi'
                      : _nameController.text.trim(),
                ),
                const SizedBox(height: QurafySpacing.space3),
                _SummaryRow(
                  label: 'Rentang',
                  value:
                      '${formatShortDate(_startDate)} → '
                      '${formatShortDate(_targetDate)}',
                ),
                const SizedBox(height: QurafySpacing.space3),
                _SummaryRow(label: 'Durasi', value: '$totalDays hari'),
                const SizedBox(height: QurafySpacing.space3),
                _SummaryRow(
                  label: 'Per hari',
                  value:
                      '~${summary.pagesPerDay > 0 ? summary.pagesPerDay.ceil() : 1} hal',
                ),
                const _CardDivider(),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMetric(
                        label: 'HALAMAN',
                        value: '${KhatamPlanCalculator.defaultTotalPages}',
                      ),
                    ),
                    Expanded(
                      child: _SummaryMetric(
                        label: 'JUZ AWAL',
                        value: '$_selectedJuz',
                      ),
                    ),
                    Expanded(
                      child: _SummaryMetric(
                        label: 'DURASI',
                        value: '$totalDays hari',
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: QurafySpacing.space6),
            SizedBox(
              width: double.infinity,
              child: QfButton(
                // Tombol mati sampai nama plan diisi — tanpa nama, tidak ada
                // yang bisa dikirim.
                onPressed: _isSubmitting || _nameController.text.trim().isEmpty
                    ? null
                    : _handleSubmitPlan,
                variant: QfButtonVariant.dark,
                size: QfButtonSize.lg,
                label: _isSubmitting ? 'Menyimpan…' : 'Buat Rencana Khatam',
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    QurafyColors colors, {
    required String hint,
    bool hasError = false,
  }) {
    return InputDecoration(
      hintText: hint,
      counterText: '',
      filled: true,
      fillColor: hasError ? _errorFill : colors.surface,
      hintStyle: TextStyle(color: colors.faint, fontSize: 15.0),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14.0,
        vertical: 14.0,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: hasError ? _errorBorder : colors.edge,
          width: hasError ? 1.5 : 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: hasError ? _errorBorder : colors.ink,
          width: 1.4,
        ),
      ),
    );
  }
}

/// Kartu putih lembut yang membungkus satu kelompok isian.
///
/// Bahasa visual "clean & modern": permukaan `surface` ber-radius 20, tanpa
/// border keras, dengan bayangan sangat halus agar terangkat tipis dari kertas.
/// Sama persis dengan kartu di layar Buat Khatam Bareng.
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

/// Garis pemisah tipis antar-blok di dalam [_FormCard].
class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
      child: Container(height: 1.0, color: context.colors.edgeSoft),
    );
  }
}

/// Field tanggal ringkas: label kecil + nilai tebal + ikon kalender.
///
/// Lebar dijaga kecil agar dua field (mulai & selesai) muat berdampingan.
/// Bila [isToday], field ditandai hijau lembut + pil "Hari ini" agar jelas.
class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  /// Tanggal jatuh hari ini — beri penekanan hijau + pil "Hari ini".
  final bool isToday;

  /// Pil kecil di kanan label (mis. jumlah hari target).
  final String? trailing;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.isToday = false,
    this.trailing,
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
                  Flexible(
                    child: _DateBadge(
                      text: 'Hari ini',
                      background: colors.accent,
                      foreground: colors.paper,
                    ),
                  ),
                ] else if (trailing != null) ...[
                  const SizedBox(width: 5.0),
                  Flexible(
                    child: _DateBadge(
                      text: trailing!,
                      background: colors.edgeSoft,
                      foreground: colors.muted,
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

/// Badge pil kecil di dalam [_DateField] (mis. "Hari ini" / "30 hari").
///
/// Dibungkus [Flexible] oleh pemanggil agar bisa menyusut & memotong teks bila
/// kolom tanggal sempit, bukan meluber keluar.
class _DateBadge extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _DateBadge({
    required this.text,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100.0),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: typography.caption.copyWith(
          color: foreground,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Pill durasi: terpilih menggelap ke `ink`, lainnya netral.
class _DurationPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DurationPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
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
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 9.0),
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12.5,
          ),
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

/// Satu kotak angka Juz di deret horizontal — terpilih menggelap ke `ink`.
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
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          '$juz',
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Baris kontrol angka: label di kiri, stepper di kanan, keterangan di bawah.
///
/// Stepper-nya tetap memakai tombol `−` / `+` + kolom angka dengan validasi
/// teks mentah, persis seperti sebelumnya — hanya tampilannya yang mengikuti
/// bahasa visual layar Buat Khatam Bareng.
class _StepperRow extends StatelessWidget {
  final String label;
  final String helper;
  final TextEditingController controller;
  final bool canDecrement;
  final bool canIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<String> onChanged;

  const _StepperRow({
    required this.label,
    required this.helper,
    required this.controller,
    required this.canDecrement,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            _StepButton(
              icon: LucideIcons.minus,
              enabled: canDecrement,
              onTap: onDecrement,
            ),
            const SizedBox(width: 6.0),
            SizedBox(
              width: 58.0,
              height: 36.0,
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                onChanged: onChanged,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  filled: true,
                  fillColor: colors.paper,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide(color: colors.edge, width: 1.0),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide(color: colors.edge, width: 1.0),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                    borderSide: BorderSide(color: colors.ink, width: 1.4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6.0),
            _StepButton(
              icon: LucideIcons.plus,
              enabled: canIncrement,
              onTap: onIncrement,
            ),
          ],
        ),
        const SizedBox(height: 4.0),
        Text(
          helper,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

/// Tombol kotak `−`/`+` dengan keadaan aktif/mati.
class _StepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 36.0,
        height: 36.0,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: BorderRadius.circular(10.0),
          border: Border.all(color: colors.edge, width: 1.0),
        ),
        child: Icon(
          icon,
          size: 16.0,
          color: enabled ? colors.ink : colors.faint,
        ),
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
              fontWeight: FontWeight.w600,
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
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 13.0,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/services/notification_permission_service.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../../../core/widgets/inputs/qf_stepper_row.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../../core/design_system/habit_icon.dart';
import '../../domain/entities/habit.dart';
import '../../domain/entities/habit_reminder.dart';
import '../../domain/habit_category_catalog.dart';
import '../../domain/habit_templates.dart';
import '../../../../core/widgets/pickers/qf_inline_time_picker.dart';
import '../widgets/habit_l10n.dart';

/// Form habit untuk membuat dan mengubah.
///
/// [initial] `null` = membuat habit baru (dengan template). Bila diisi, form
/// dipakai untuk mengubah habit yang sudah ada: template disembunyikan dan
/// kategori/penanda ditampilkan read-only karena `PATCH /habits/:id` tidak
/// mengizinkan perubahan `category` maupun `mode` (`docs/api-contract.md` §12.3).
///
/// Mengembalikan [Habit] lewat `Navigator.pop(context, habit)` saat simpan.
class HabitFormPage extends StatefulWidget {
  final Habit? initial;

  const HabitFormPage({super.key, this.initial});

  @override
  State<HabitFormPage> createState() => _HabitFormPageState();
}

class _HabitFormPageState extends State<HabitFormPage> {
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  final _unitController = TextEditingController();

  HabitMode _mode = HabitMode.done;
  HabitCategoryOption _categoryOption = habitCategoryCatalog.first;

  /// Kategori lanjutan (10 terakhir) disembunyikan sampai pengguna mengetuk
  /// pil "+10 kategori".
  bool _showAllCategories = false;
  bool _isPinned = false;

  /// Kartu template terbuka sejak awal; bisa dilipat agar form ringkas.
  bool _templatesOpen = true;

  /// Konteks kapan habit biasanya dilakukan. Opsional dan tidak menjadwalkan
  /// notifikasi — jam notifikasi ada di kartu Pengingat.
  String _schedule = '';

  /// Tanggal pertama habit boleh dicentang. `null` = belum dipilih, server
  /// memakai hari ini. Boleh di masa depan; server menandainya `upcoming`
  /// sampai tanggal itu tiba (`docs/api-contract.md` §12.2).
  DateTime? _startDate;

  /// Pengingat harian. [HabitReminder.defaultTime] dipakai sebagai nilai awal;
  /// `_reminderTouched` mencegah pengingat ikut tersimpan bila pengguna tidak
  /// pernah menyentuh kartu ini.
  bool _reminderTouched = false;
  bool _reminderEnabled = false;
  int _reminderHour = 5;
  int _reminderMinute = 0;
  bool _reminderTimeOpen = false;

  static const _schedules = <String>[
    'Setelah Subuh',
    'Pagi',
    'Siang',
    'Sore',
    'Setelah Maghrib',
    'Malam',
  ];

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onChanged);
    _targetController.addListener(_onChanged);
    _unitController.addListener(_onChanged);

    final initial = widget.initial;
    if (initial == null) return;

    _nameController.text = initial.title;
    _targetController.text = initial.target?.toString() ?? '';
    _unitController.text = initial.targetUnit;
    _mode = initial.mode;
    _categoryOption = habitCategoryCatalog.firstWhere(
      (option) => option.category == initial.category,
      orElse: () => habitCategoryCatalog.first,
    );
    _schedule = initial.scheduleLabel.trim();
    final startDate = initial.startDate;
    if (startDate != null) _startDate = DateTime.tryParse(startDate);
    _isPinned = initial.isPinned;
    _reminderTouched = initial.reminder != null;
    _reminderEnabled = initial.reminder?.enabled ?? false;
    _reminderHour = initial.reminder?.time.hour ?? 5;
    _reminderMinute = initial.reminder?.time.minute ?? 0;
  }

  bool get _isEditing => widget.initial != null;

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _nameController.removeListener(_onChanged);
    _targetController.removeListener(_onChanged);
    _unitController.removeListener(_onChanged);
    _nameController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _nameController.text.trim().isNotEmpty && _startDate != null;

  String get _reminderLabel =>
      '${_reminderHour.toString().padLeft(2, '0')}:'
      '${_reminderMinute.toString().padLeft(2, '0')}';

  /// Sepuluh kategori dasar; sisanya hanya tampil setelah "lihat semua".
  static const int _baseCategoryCount = 10;

  List<HabitCategoryOption> get _baseCategories =>
      habitCategoryCatalog.take(_baseCategoryCount).toList();

  List<HabitCategoryOption> get _extraCategories =>
      habitCategoryCatalog.skip(_baseCategoryCount).toList();

  /// Pilihan jadwal yang tampil. Nilai lama di luar daftar (mis. dari template
  /// atau input bebas versi sebelumnya) tetap ditampilkan sebagai pill terpilih
  /// supaya membuka form edit tidak menghapus konteks yang sudah tersimpan.
  List<String> get _scheduleOptions {
    final selected = _schedule.toLowerCase();
    final hasMatch = _schedules.any((v) => v.toLowerCase() == selected);
    if (_schedule.isEmpty || hasMatch) return _schedules;
    return [_schedule, ..._schedules];
  }

  /// Satu pill kategori: ikon kategori di kiri, lalu labelnya.
  Widget _categoryPill(BuildContext context, HabitCategoryOption option) {
    final colors = context.colors;
    final isSelected = option.category == _categoryOption.category;

    return QfPill(
      label: localizedHabitCategoryLabel(context, option.category),
      isSelected: isSelected,
      leading: Icon(
        HabitIcon.of(option.iconKey),
        size: 13.0,
        color: isSelected ? colors.accent : colors.muted,
      ),
      onTap: () => setState(() => _categoryOption = option),
    );
  }

  void _save() {
    final name = _nameController.text.trim();
    final startDate = _startDate;
    if (name.isEmpty || startDate == null) return;
    final startDateKey = Habit.dateKey(startDate);

    final isIncrement = _mode == HabitMode.increment;
    final reminder = _reminderTouched
        ? HabitReminder(
            enabled: _reminderEnabled,
            time: HabitReminderTime(
              hour: _reminderHour,
              minute: _reminderMinute,
            ),
          )
        : null;
    final target = isIncrement
        ? (int.tryParse(_targetController.text.trim()) ?? 1)
        : null;
    final targetUnit = isIncrement ? _unitController.text.trim() : '';

    final initial = widget.initial;
    if (initial != null) {
      // PATCH hanya membawa startDate bila benar-benar berubah, supaya habit
      // lama tanpa startDate tidak tiba-tiba dipindah ke hari ini.
      final baseline = initial.startDate ?? Habit.dateKey(DateTime.now());
      Navigator.of(context).pop(
        initial.copyWith(
          title: name,
          scheduleLabel: _schedule,
          target: target,
          targetUnit: targetUnit,
          isPinned: _isPinned,
          reminder: reminder,
          startDate: startDateKey == baseline ? null : startDateKey,
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      Habit(
        id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
        title: name,
        iconKey: _categoryOption.iconKey,
        category: _categoryOption.category,
        isPrayer: false,
        mode: _mode,
        scheduleLabel: _schedule,
        target: target,
        targetUnit: targetUnit,
        isPinned: _isPinned,
        reminder: reminder,
        startDate: startDateKey,
      ),
    );
  }

  /// Isi form dari template, tanpa langsung menyimpan.
  ///
  /// Satu ketukan hanya memindahkan nilai template ke isian; pengguna tetap
  /// bisa mengubah nama, target, atau jadwal sebelum menekan Simpan.
  void _applyTemplate(BuildContext context, HabitTemplate t) {
    final isIncrement = t.mode == HabitMode.increment;
    _nameController.text = localizedHabitTemplateTitle(context, t.title);
    _targetController.text = isIncrement ? '${t.target ?? 1}' : '';
    _unitController.text = isIncrement ? t.targetUnit : '';

    setState(() {
      _mode = t.mode;
      _categoryOption = habitCategoryCatalog.firstWhere(
        (option) => option.category == t.category,
        orElse: () => habitCategoryCatalog.first,
      );
      _schedule = t.scheduleLabel;
      // Galeri dilipat supaya isian yang baru terisi langsung terlihat.
      _templatesOpen = false;
    });
  }

  /// Ubah target dengan tombol `−` / `+`. Nilai selalu ≥ 1 agar tidak ada
  /// target kosong saat mode hitung dipilih.
  void _stepTarget(int delta) {
    final current = int.tryParse(_targetController.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 9999);
    setState(() => _targetController.text = '$next');
  }

  /// Pilih tanggal mulai. Tanggal lampau tidak ditawarkan: habit yang sudah
  /// berjalan tidak perlu dimundurkan, dan server menolak startDate yang
  /// mendahului entry yang ada (`docs/api-contract.md` §12.3).
  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = _startDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current == null || current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: DateTime(now.year + 3),
      helpText: context.l10n.habitFormPickStartDateTitle,
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  bool get _startsInFuture {
    final startDate = _startDate;
    return startDate != null &&
        Habit.dateKey(startDate).compareTo(Habit.dateKey(DateTime.now())) > 0;
  }

  /// Label tanggal mulai: `Hari ini`, `Besok`, atau tanggal penuh. Kosong bila
  /// belum dipilih.
  String _startDateLabel(BuildContext context) {
    final startDate = _startDate;
    if (startDate == null) return '';
    final now = DateTime.now();
    final days = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (days == 0) return context.l10n.habitFormToday;
    if (days == 1) return context.l10n.habitFormTomorrow;
    return formatShortDate(startDate);
  }

  void _onTargetChanged(String val) {
    final parsed = int.tryParse(val);
    if (parsed == null) return;
    final clamped = parsed.clamp(1, 9999);
    if ('$clamped' != val) {
      _targetController.text = '$clamped';
      _targetController.selection = TextSelection.collapsed(
        offset: '$clamped'.length,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final hasTarget = _mode == HabitMode.increment;
    final targetText = hasTarget && _targetController.text.trim().isNotEmpty
        ? '${_targetController.text.trim()}'
              '${_unitController.text.trim().isNotEmpty ? ' ${_unitController.text.trim()}' : ''}'
        : null;
    final nameText = _nameController.text.trim();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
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
          _isEditing
              ? context.l10n.habitFormEditTitle
              : context.l10n.habitFormCreateTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typo.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w500,
            fontSize: 17.0,
            letterSpacing: -0.2,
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
          // Judul + satu kalimat pengantar — tanpa blok hero.
          Text(
            _isEditing
                ? context.l10n.habitFormEditHeading
                : context.l10n.habitFormCreateHeading,
            style: typo.heading.copyWith(
              color: colors.ink,
              fontSize: 21.0,
              fontWeight: FontWeight.w600,
              height: 1.3,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            _isEditing
                ? context.l10n.habitFormEditIntro
                : context.l10n.habitFormCreateIntro,
            style: typo.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
              height: 1.6,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),

          // ── Kartu 1: Template ──────────────────────────────────────────
          if (!_isEditing) ...[
            GestureDetector(
              onTap: () => setState(() => _templatesOpen = !_templatesOpen),
              child: QfFormCard(
                title: context.l10n.habitFormFromTemplate,
                haveContent: _templatesOpen,
                trailing: _TemplateToggle(
                  isOpen: _templatesOpen,
                  onToggle: () =>
                      setState(() => _templatesOpen = !_templatesOpen),
                ),
                children: [
                  _TemplateGallery(
                    isOpen: _templatesOpen,
                    onPick: (template) => _applyTemplate(context, template),
                  ),
                ],
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
          ],

          // ── Kartu 2: Detail habit ──────────────────────────────────────
          QfFormCard(
            title: context.l10n.habitFormDetails,
            children: [
              QfTextField(
                controller: _nameController,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                hint: context.l10n.habitFormNameHint,
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // ── Kartu 3: Kategori & penanda ────────────────────────────────
          QfFormCard(
            title: context.l10n.habitFormCategorySection,
            children: [
              if (_isEditing)
                _LockedValue(
                  label: context.l10n.habitFormCategory,
                  value: localizedHabitCategoryLabel(
                    context,
                    _categoryOption.category,
                  ),
                )
              else
                // Kategori — badge selection; 10 kategori tambahan muncul
                // langsung di kartu dengan animasi tinggi setelah diketuk.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: QurafySpacing.space2,
                      runSpacing: QurafySpacing.space2,
                      children: [
                        for (final option in _baseCategories)
                          _categoryPill(context, option),
                        QfPill(
                          label: _showAllCategories
                              ? context.l10n.habitFormFewer
                              : context.l10n.habitFormMoreCategories(
                                  _extraCategories.length,
                                ),
                          isSelected: false,
                          onTap: () => setState(
                            () => _showAllCategories = !_showAllCategories,
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topLeft,
                      child: _showAllCategories
                          ? Padding(
                              padding: const EdgeInsets.only(
                                top: QurafySpacing.space2,
                              ),
                              child: Wrap(
                                spacing: QurafySpacing.space2,
                                runSpacing: QurafySpacing.space2,
                                children: [
                                  for (final option in _extraCategories)
                                    _categoryPill(context, option),
                                ],
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),

              const QfCardDivider(),

              // Penanda — tab slider saat membuat; read-only saat mengubah.
              if (_isEditing)
                _LockedValue(
                  label: context.l10n.habitFormTracking,
                  value: _mode == HabitMode.increment
                      ? context.l10n.habitFormCount
                      : context.l10n.habitFormChecklist,
                )
              else
                QfSegmentedTabs(
                  labels: [
                    context.l10n.habitFormChecklist,
                    context.l10n.habitFormCount,
                  ],
                  selectedIndex: _mode == HabitMode.increment ? 1 : 0,
                  onChanged: (i) {
                    setState(() {
                      _mode = i == 1 ? HabitMode.increment : HabitMode.done;
                      // Masuk mode hitung dengan target kosong: isi 1 supaya
                      // stepper langsung bisa dipakai tanpa langkah tambahan.
                      if (_mode == HabitMode.increment &&
                          _targetController.text.trim().isEmpty) {
                        _targetController.text = '1';
                      }
                    });
                  },
                ),

              // Target berdiri langsung di bawah slider — tanpa sheet.
              if (hasTarget) ...[
                const SizedBox(height: QurafySpacing.space3),
                _TargetStepper(
                  controller: _targetController,
                  unitController: _unitController,
                  onStep: _stepTarget,
                  onTargetChanged: _onTargetChanged,
                ),
              ],
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // ── Kartu 4: Jadwal & penempatan ───────────────────────────────
          QfFormCard(
            title: context.l10n.habitFormScheduleSection,
            children: [
              // Jadwal hanya konteks; jam notifikasi diatur di kartu
              // Pengingat. Karena itu tidak ada pemilih jam di sini.
              Wrap(
                spacing: QurafySpacing.space2,
                runSpacing: QurafySpacing.space2,
                children: [
                  for (final v in _scheduleOptions)
                    QfPill(
                      label: localizedHabitScheduleLabel(context, v),
                      isSelected: v.toLowerCase() == _schedule.toLowerCase(),
                      // Ketuk ulang = batalkan pilihan.
                      onTap: () => setState(
                        () => _schedule =
                            v.toLowerCase() == _schedule.toLowerCase() ? '' : v,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6.0),
              Text(
                context.l10n.habitFormScheduleHint,
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  height: 1.4,
                  color: colors.faint,
                ),
              ),

              const QfCardDivider(),

              // Mulai — boleh di masa depan; habit tampil "Mendatang" sampai
              // tanggal ini tiba.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _pickStartDate,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.habitFormStarts,
                        style: typo.body.copyWith(
                          fontSize: 13.5,
                          color: colors.ink,
                        ),
                      ),
                    ),
                    Text(
                      _startDate == null
                          ? context.l10n.habitFormPickStartDate
                          : _startDateLabel(context),
                      style: typo.body.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _startDate == null
                            ? colors.faint
                            : colors.accent,
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 15.0,
                      color: colors.faint,
                    ),
                  ],
                ),
              ),

              const QfCardDivider(),

              // Pin — sakelar yang sama dengan pengaturan notifikasi.
              _PinRow(
                value: _isPinned,
                onChanged: (v) => setState(() => _isPinned = v),
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // ── Kartu 5: Pengingat ─────────────────────────────────────────
          QfFormCard(
            title: context.l10n.habitFormReminderSection,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.bell, size: 16.0, color: colors.muted),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.l10n.habitFormDailyNotification,
                          style: typo.body.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 3.0),
                        Text(
                          _reminderEnabled
                              ? context.l10n.habitFormReminderOn
                              : context.l10n.habitFormReminderOff,
                          style: typo.caption.copyWith(
                            fontSize: 11.5,
                            height: 1.4,
                            color: colors.faint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Switch.adaptive(
                    value: _reminderEnabled,
                    activeTrackColor: colors.accent,
                    onChanged: (value) async {
                      setState(() {
                        _reminderTouched = true;
                        _reminderEnabled = value;
                        if (!value) _reminderTimeOpen = false;
                      });
                      if (!value || !context.mounted) return;

                      final granted =
                          await NotificationPermissionService.isGranted();
                      if (!granted && context.mounted) {
                        QfSnackBar.warning(
                          context,
                          context.l10n.habitFormReminderPermission,
                        );
                      }
                    },
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _reminderEnabled
                    ? Column(
                        children: [
                          const QfCardDivider(),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(
                              () => _reminderTimeOpen = !_reminderTimeOpen,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    context.l10n.habitFormReminderTime,
                                    style: typo.body.copyWith(
                                      fontSize: 13.5,
                                      color: colors.ink,
                                    ),
                                  ),
                                ),
                                Text(
                                  _reminderLabel,
                                  style: typo.body.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: colors.accent,
                                  ),
                                ),
                                const SizedBox(width: 4.0),
                                Icon(
                                  _reminderTimeOpen
                                      ? LucideIcons.chevronUp
                                      : LucideIcons.chevronDown,
                                  size: 15.0,
                                  color: colors.faint,
                                ),
                              ],
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _reminderTimeOpen
                                ? Padding(
                                    padding: const EdgeInsets.only(
                                      top: QurafySpacing.space3,
                                    ),
                                    child: QfInlineTimePicker(
                                      hour: _reminderHour,
                                      minute: _reminderMinute,
                                      onChanged: (hour, minute) => setState(() {
                                        _reminderTouched = true;
                                        _reminderHour = hour;
                                        _reminderMinute = minute;
                                      }),
                                      onMinuteSelected: () => setState(
                                        () => _reminderTimeOpen = false,
                                      ),
                                    ),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // ── Kartu 6: Ringkasan ─────────────────────────────────────────
          QfFormCard(
            title: context.l10n.habitFormSummary,
            children: [
              // Satu paragraf tenang: nilai ditebalkan sedang, label mengalir
              // di kalimat — bukan tabel label/nilai berbaris tebal.
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: nameText.isEmpty
                          ? context.l10n.habitFormUnnamed
                          : nameText,
                      style: typo.body.copyWith(
                        color: colors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        height: 1.6,
                      ),
                    ),
                    TextSpan(
                      text:
                          ' · ${localizedHabitCategoryLabel(context, _categoryOption.category)} · ',
                      style: typo.body.copyWith(
                        color: colors.muted,
                        fontSize: 13.0,
                        height: 1.6,
                      ),
                    ),
                    TextSpan(
                      text: hasTarget
                          ? (targetText != null
                                ? context.l10n.habitSummaryCountTarget(
                                    targetText,
                                  )
                                : context.l10n.habitSummaryCount)
                          : context.l10n.habitSummaryChecklist,
                      style: typo.body.copyWith(
                        color: colors.muted,
                        fontSize: 13.0,
                        height: 1.6,
                      ),
                    ),
                    TextSpan(
                      text:
                          ' · ${_schedule.isEmpty ? context.l10n.habitSummaryNoSchedule : localizedHabitScheduleLabel(context, _schedule)}',
                      style: typo.body.copyWith(
                        color: colors.muted,
                        fontSize: 13.0,
                        height: 1.6,
                      ),
                    ),
                    if (_reminderEnabled)
                      TextSpan(
                        text:
                            ' · ${context.l10n.habitSummaryReminder(_reminderLabel)}',
                        style: typo.body.copyWith(
                          color: colors.muted,
                          fontSize: 13.0,
                          height: 1.6,
                        ),
                      ),
                    if (_startsInFuture)
                      TextSpan(
                        text:
                            ' · ${context.l10n.habitSummaryStarts(_startDateLabel(context))}',
                        style: typo.body.copyWith(
                          color: colors.muted,
                          fontSize: 13.0,
                          height: 1.6,
                        ),
                      ),
                  ],
                ),
              ),
              if (_isPinned) ...[
                const SizedBox(height: 6.0),
                Row(
                  children: [
                    Icon(LucideIcons.pin, size: 12.5, color: colors.accent),
                    const SizedBox(width: 5.0),
                    Text(
                      context.l10n.habitFormPinnedTop,
                      style: typo.caption.copyWith(
                        fontSize: 11.5,
                        color: colors.accent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),

          const SizedBox(height: QurafySpacing.space6),
          QfButton(
            // Tombol mati sampai nama habit dan tanggal mulai diisi.
            onPressed: _canSave ? _save : null,
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            label: _isEditing
                ? context.l10n.habitFormSaveEdit
                : context.l10n.habitFormSaveCreate,
            expand: true,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Template
// ---------------------------------------------------------------------------

/// Tombol lipat/buka galeri, diletakkan di kanan judul kartu template.
class _TemplateToggle extends StatelessWidget {
  final bool isOpen;
  final VoidCallback onToggle;

  const _TemplateToggle({required this.isOpen, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return GestureDetector(
      onTap: onToggle,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isOpen ? context.l10n.habitFormHide : context.l10n.habitFormShow,
            style: typo.caption.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: colors.faint,
            ),
          ),
          const SizedBox(width: 3.0),
          AnimatedRotation(
            turns: isOpen ? 0.25 : 0.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: Icon(
              LucideIcons.chevronRight,
              size: 15.0,
              color: colors.faint,
            ),
          ),
        ],
      ),
    );
  }
}

/// Galeri template: **satu kartu per template**, mengalir dalam tiga kolom.
///
/// Tetap opsional — user boleh langsung menulis nama sendiri. Mengetuk satu
/// kartu mengisi form dari template itu (lihat `_applyTemplate`), dan isian
/// tetap bisa diubah sebelum disimpan.
///
/// Bentuk kartunya mengikuti kartu sholat fardhu (radius 12, border tipis) dan
/// **tanpa ikon besar**: yang dibaca cukup nama dan satu baris keterangan.
class _TemplateGallery extends StatelessWidget {
  final bool isOpen;
  final void Function(HabitTemplate) onPick;

  const _TemplateGallery({required this.isOpen, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final all = [...HabitTemplates.ibadah, ...HabitTemplates.selfCare];

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: isOpen
          ? LayoutBuilder(
              builder: (context, constraints) {
                const gap = QurafySpacing.space2;
                const columns = 3;
                final itemWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: all
                      .map(
                        (t) => _TemplateCard(
                          template: t,
                          width: itemWidth,
                          onTap: () => onPick(t),
                        ),
                      )
                      .toList(),
                );
              },
            )
          : Offstage(),
    );
  }
}

/// Satu kartu template: berdiri sendiri, selalu netral.
class _TemplateCard extends StatelessWidget {
  final HabitTemplate template;

  /// Lebar dari induk (sepertiga baris) agar tiga kolom selalu presisi.
  final double width;
  final VoidCallback onTap;

  const _TemplateCard({
    required this.template,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    // Keterangan: target untuk habit berhitung, jadwal untuk sisanya.
    final meta = template.mode == HabitMode.increment && template.target != null
        ? '${template.target} ${template.targetUnit}'
        : localizedHabitScheduleLabel(context, template.scheduleLabel);

    return SizedBox(
      width: width,
      child: DecoratedBox(
        // Gradasi ringan, bukan kotak bergaris: kartu template terbaca sebagai
        // pilihan ringan, bukan tombol.
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.edgeSoft.withValues(alpha: 0.70), colors.surface],
          ),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12.0),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12.0),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        HabitIcon.of(template.iconKey),
                        size: 10.0,
                        color: colors.muted,
                      ),
                      SizedBox(width: QurafySpacing.space1),
                      // Tanpa `Expanded`, teks judul mengukur lebar alaminya di
                      // dalam Row dan meluberi kolomnya.
                      Expanded(
                        child: Text(
                          localizedHabitTemplateTitle(context, template.title),
                          style: typo.body.copyWith(
                            fontSize: 11.5,
                            height: 1.3,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.1,
                            color: colors.ink,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 2.0),
                    Text(
                      meta,
                      style: typo.caption.copyWith(
                        fontSize: 9.5,
                        height: 1.2,
                        color: colors.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Nilai read-only saat mengubah habit
// ---------------------------------------------------------------------------

/// Baris label–nilai tanpa kontrol, untuk field yang tidak boleh diubah lewat
/// `PATCH /habits/:id` (`category` dan `mode`).
class _LockedValue extends StatelessWidget {
  final String label;
  final String value;

  const _LockedValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: typo.body.copyWith(fontSize: 13.5, color: colors.muted),
          ),
        ),
        Text(
          value,
          style: typo.body.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: colors.ink,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pin (sakelar seperti pengaturan notifikasi)
// ---------------------------------------------------------------------------

class _PinRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PinRow({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.habitFormPinTitle,
                style: typo.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 3.0),
              Text(
                context.l10n.habitFormPinSubtitle,
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  height: 1.4,
                  color: colors.faint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: QurafySpacing.space3),
        // Sakelar yang sama dengan pengaturan notifikasi.
        Switch.adaptive(
          value: value,
          activeTrackColor: colors.accent,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Target — inline, tepat di bawah slider penanda
// ---------------------------------------------------------------------------

/// Baris target untuk mode hitung: label + stepper `−` / `+` dengan kolom
/// angka, lalu kolom satuan di bawahnya.
///
/// Tidak ada sheet: begitu penanda bergeser ke "Hitung jumlah", isiannya
/// langsung terbuka di tempat — satu gerakan, tanpa lapisan tambahan.
class _TargetStepper extends StatelessWidget {
  final TextEditingController controller;
  final TextEditingController unitController;
  final ValueChanged<int> onStep;
  final ValueChanged<String> onTargetChanged;

  const _TargetStepper({
    required this.controller,
    required this.unitController,
    required this.onStep,
    required this.onTargetChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final canDecrement = (int.tryParse(controller.text.trim()) ?? 1) > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Stepper baku Qurafy — bentuk yang sama dengan "Ayat ke-" dan
        // "Nomor halaman" di layar Buat Rencana Khatam. Helper diisi supaya
        // baris ini punya keterangan seperti stepper di sana; tanpa itu kolom
        // angka tampak menggantung sendirian.
        QfStepperRow(
          label: context.l10n.habitFormDailyTarget,
          helper: context.l10n.habitFormDailyTargetHelper,
          controller: controller,
          canDecrement: canDecrement,
          // Target habit tidak punya batas atas: naik terus boleh.
          canIncrement: true,
          onDecrement: () => onStep(-1),
          onIncrement: () => onStep(1),
          onChanged: onTargetChanged,
        ),
        const SizedBox(height: QurafySpacing.space2),
        // Satuan di baris sendiri agar stepper tetap ringkas di layar sempit.
        QfInlineField(
          controller: unitController,
          hint: context.l10n.habitFormUnitHint,
          style: typo.body.copyWith(color: colors.ink, fontSize: 13.5),
        ),
      ],
    );
  }
}

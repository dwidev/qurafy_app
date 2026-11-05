import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../../../core/widgets/inputs/qf_field_row.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../../../core/widgets/inputs/qf_stepper_row.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../../domain/entities/habit.dart';
import '../../domain/habit_templates.dart';
import '../widgets/habit_icon.dart';

/// Form pembuatan habit.
///
/// Komposisinya mengikuti **Buat Rencana Khatam** supaya semua form di app
/// terbaca sama:
/// 1. AppBar ringkas + judul besar & satu kalimat pengantar.
/// 2. Kartu-kartu berjudul ([_FormCard]) — tiap kartu satu kelompok isian,
///    dipisah garis tipis di dalamnya.
/// 3. Kartu **Ringkasan** yang merangkum pilihan sebelum disimpan.
/// 4. Satu tombol besar penuh lebar di dasar halaman.
///
/// Kontrol di dalam kartu tetap yang sudah dikenal dari halaman lain: pill
/// (kategori & waktu), tab slider (penanda), sakelar pengaturan notifikasi
/// (pin), dan kartu template dua kolom.
///
/// Mengembalikan [Habit] lewat `Navigator.pop(context, habit)` saat simpan.
class CreateHabitPage extends StatefulWidget {
  const CreateHabitPage({super.key});

  @override
  State<CreateHabitPage> createState() => _CreateHabitPageState();
}

class _CreateHabitPageState extends State<CreateHabitPage> {
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  final _unitController = TextEditingController();

  HabitMode _mode = HabitMode.done;
  HabitCategory _category = HabitCategory.other;
  String _iconKey = 'star';
  bool _isPinned = false;

  /// Kartu template terbuka sejak awal; bisa dilipat agar form ringkas.
  bool _templatesOpen = true;

  /// Waktu terpilih. Boleh kosong — waktu memang opsional.
  String _schedule = '';

  static const _schedules = <String>[
    'Setelah Subuh',
    'Pagi',
    'Siang',
    'Sore',
    'Setelah Maghrib',
    'Malam',
  ];

  static const _categoryLabels = <HabitCategory, String>{
    HabitCategory.prayer: 'Sholat',
    HabitCategory.ibadah: 'Ibadah',
    HabitCategory.quran: 'Qur\'an',
    HabitCategory.selfCare: 'Perawatan diri',
    HabitCategory.learning: 'Belajar',
    HabitCategory.other: 'Lainnya',
  };

  static String _iconLabel(String key) => switch (key) {
    'sunrise' => 'Matahari terbit',
    'sun' => 'Matahari',
    'cloudSun' => 'Siang',
    'sunset' => 'Terbenam',
    'moon' => 'Malam',
    'bookOpen' => 'Mushaf',
    'book' => 'Buku',
    'heart' => 'Hati',
    'handHeart' => 'Sedekah',
    'activity' => 'Aktivitas',
    'droplet' => 'Air',
    'bed' => 'Tidur',
    _ => 'Bintang',
  };

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onChanged);
    _targetController.addListener(_onChanged);
    _unitController.addListener(_onChanged);
  }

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

  bool get _canSave => _nameController.text.trim().isNotEmpty;

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final isIncrement = _mode == HabitMode.increment;

    Navigator.of(context).pop(
      Habit(
        id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
        title: name,
        iconKey: _iconKey,
        category: _category,
        isPrayer: _category == HabitCategory.prayer,
        mode: _mode,
        scheduleLabel: _schedule,
        target: isIncrement
            ? int.tryParse(_targetController.text.trim())
            : null,
        targetUnit: isIncrement ? _unitController.text.trim() : '',
        isPinned: _isPinned,
      ),
    );
  }

  /// Pilih template = langsung jadi.
  ///
  /// Template bukan sekadar "mengisi form": satu ketukan membuat habit dari
  /// template itu dan halaman ditutup. Karena itu tidak ada penanda terpilih —
  /// begitu diketuk, form ini memang sudah selesai.
  void _applyTemplate(HabitTemplate t) {
    Navigator.of(context).pop(
      Habit(
        id: 'template-${DateTime.now().millisecondsSinceEpoch}',
        title: t.title,
        iconKey: t.iconKey,
        category: t.category,
        isPrayer: t.category == HabitCategory.prayer,
        mode: t.mode,
        scheduleLabel: t.scheduleLabel,
        target: t.mode == HabitMode.increment ? t.target : null,
        targetUnit: t.mode == HabitMode.increment ? t.targetUnit : '',
        isPinned: false,
      ),
    );
  }

  Future<void> _pickIcon() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SheetShell(
        title: 'Ikon',
        child: _IconSheet(selected: _iconKey),
      ),
    );
    if (picked != null) setState(() => _iconKey = picked);
  }

  /// Ubah target dengan tombol `−` / `+`. Nilai selalu ≥ 1 agar tidak ada
  /// target kosong saat mode hitung dipilih.
  void _stepTarget(int delta) {
    final current = int.tryParse(_targetController.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 9999);
    setState(() => _targetController.text = '$next');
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
          'Habit Baru',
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
            'Tentukan kebiasaanmu',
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
            'Beri nama, pilih cara menandainya, lalu atur kapan ia muncul. '
            'Template bisa jadi titik awal.',
            style: typo.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
              height: 1.6,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),

          // ── Kartu 1: Template ──────────────────────────────────────────
          QfFormCard(
            title: 'Mulai dari template',
            trailing: _TemplateToggle(
              isOpen: _templatesOpen,
              onToggle: () => setState(() => _templatesOpen = !_templatesOpen),
            ),
            children: [
              _TemplateGallery(isOpen: _templatesOpen, onPick: _applyTemplate),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // ── Kartu 2: Detail habit ──────────────────────────────────────
          QfFormCard(
            title: 'Detail habit',
            children: [
              QfTextField(
                controller: _nameController,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                hint: 'Nama habit, mis. Tilawah Al-Qur\'an',
              ),

              const QfCardDivider(),

              // Ikon: satu baris ketuk untuk membuka pemilih.
              QfFieldRow(
                label: 'Ikon',
                onTap: _pickIcon,
                leading: Icon(
                  HabitIcon.of(_iconKey),
                  size: 15.0,
                  color: colors.muted,
                ),
                value: _iconLabel(_iconKey),
              ),
            ],
          ),

          const SizedBox(height: QurafySpacing.space4),

          // ── Kartu 3: Kategori & penanda ────────────────────────────────
          QfFormCard(
            title: 'Kategori & penanda',
            children: [
              // Kategori — badge selection.
              Wrap(
                spacing: QurafySpacing.space2,
                runSpacing: QurafySpacing.space2,
                children: [
                  for (final e in _categoryLabels.entries)
                    QfPill(
                      label: e.value,
                      isSelected: e.key == _category,
                      onTap: () => setState(() => _category = e.key),
                    ),
                ],
              ),

              const QfCardDivider(),

              // Penanda — tab slider.
              QfSegmentedTabs(
                labels: const ['Ceklis', 'Hitung jumlah'],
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

          // ── Kartu 4: Waktu & penempatan ────────────────────────────────
          QfFormCard(
            title: 'Waktu & penempatan',
            children: [
              // Waktu — badge selection, boleh dikosongkan.
              Wrap(
                spacing: QurafySpacing.space2,
                runSpacing: QurafySpacing.space2,
                children: [
                  for (final v in _schedules)
                    QfPill(
                      label: v,
                      isSelected: v == _schedule,
                      // Ketuk ulang = batalkan pilihan.
                      onTap: () =>
                          setState(() => _schedule = v == _schedule ? '' : v),
                    ),
                ],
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

          // ── Kartu 5: Ringkasan ─────────────────────────────────────────
          QfFormCard(
            title: 'Ringkasan',
            children: [
              // Satu paragraf tenang: nilai ditebalkan sedang, label mengalir
              // di kalimat — bukan tabel label/nilai berbaris tebal.
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: nameText.isEmpty ? 'Habit tanpa nama' : nameText,
                      style: typo.body.copyWith(
                        color: colors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        height: 1.6,
                      ),
                    ),
                    TextSpan(
                      text: ' · ${_categoryLabels[_category]!} · ',
                      style: typo.body.copyWith(
                        color: colors.muted,
                        fontSize: 13.0,
                        height: 1.6,
                      ),
                    ),
                    TextSpan(
                      text: hasTarget
                          ? 'hitung${targetText != null ? ' $targetText' : ''}'
                          : 'ceklis',
                      style: typo.body.copyWith(
                        color: colors.muted,
                        fontSize: 13.0,
                        height: 1.6,
                      ),
                    ),
                    TextSpan(
                      text:
                          ' · ${_schedule.isEmpty ? 'kapan saja' : _schedule}',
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
                      'Disematkan di paling atas',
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
            // Tombol mati sampai nama habit diisi.
            onPressed: _canSave ? _save : null,
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            label: 'Simpan Habit',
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
            isOpen ? 'Sembunyikan' : 'Tampilkan',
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

/// Galeri template: **satu kartu per template**, mengalir dalam dua kolom.
///
/// Tetap opsional — user boleh langsung menulis nama sendiri. Mengetuk satu
/// kartu **langsung membuat habit dari template itu** (lihat
/// `_applyTemplate`), jadi tidak ada penanda "terpilih": kartunya selalu netral
/// dan hanya bereaksi saat ditekan.
///
/// Bentuk kartunya mengikuti kartu sholat fardhu (radius 12, border tipis) dan
/// **tanpa ikon**: yang dibaca cukup nama dan satu baris keterangan.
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
                final itemWidth = (constraints.maxWidth - gap) / 2;

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final t in all)
                      _TemplateCard(
                        template: t,
                        width: itemWidth,
                        onTap: () => onPick(t),
                      ),
                  ],
                );
              },
            )
          : const SizedBox(width: double.infinity),
    );
  }
}

/// Satu kartu template: berdiri sendiri, selalu netral.
class _TemplateCard extends StatelessWidget {
  final HabitTemplate template;

  /// Lebar dari induk (setengah baris) agar dua kolom selalu presisi.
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
        : template.scheduleLabel;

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
              padding: const EdgeInsets.fromLTRB(11.0, 10.0, 11.0, 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    template.title,
                    style: typo.body.copyWith(
                      fontSize: 12.5,
                      height: 1.3,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
                      color: colors.ink,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 3.0),
                    Text(
                      meta,
                      style: typo.caption.copyWith(
                        fontSize: 10.5,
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
                'Pin di paling atas',
                style: typo.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 3.0),
              Text(
                'Selalu muncul sebelum yang lain',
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
// Sheet
// ---------------------------------------------------------------------------

/// Kerangka sheet: pegangan tipis, judul kecil, isi, aman dari keyboard.
class _SheetShell extends StatelessWidget {
  final String title;
  final Widget child;

  const _SheetShell({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 32.0,
                  height: 3.0,
                  margin: const EdgeInsets.only(top: 10.0, bottom: 14.0),
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space5,
                ),
                child: Text(
                  title,
                  style: typo.label.copyWith(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    color: colors.muted,
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetOption extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback onTap;

  const _SheetOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space5,
          vertical: 14.0,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16.0,
                color: selected ? colors.accent : colors.muted,
              ),
              const SizedBox(width: QurafySpacing.space3),
            ],
            Expanded(
              child: Text(
                label,
                style: typo.body.copyWith(
                  fontSize: 14.0,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? colors.ink : colors.body,
                ),
              ),
            ),
            if (selected)
              Icon(LucideIcons.check, size: 16.0, color: colors.accent),
          ],
        ),
      ),
    );
  }
}

class _IconSheet extends StatelessWidget {
  final String selected;

  const _IconSheet({required this.selected});

  static const items = <String, String>{
    'sunrise': 'Matahari terbit',
    'sun': 'Matahari',
    'cloudSun': 'Siang',
    'sunset': 'Terbenam',
    'moon': 'Malam',
    'star': 'Bintang',
    'bookOpen': 'Mushaf',
    'book': 'Buku',
    'heart': 'Hati',
    'handHeart': 'Sedekah',
    'activity': 'Aktivitas',
    'droplet': 'Air',
    'bed': 'Tidur',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final e in items.entries)
            _SheetOption(
              label: e.value,
              icon: HabitIcon.of(e.key),
              selected: e.key == selected,
              onTap: () => Navigator.of(context).pop(e.key),
            ),
        ],
      ),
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
          label: 'Target harian',
          helper: 'Berapa kali target ini ingin kamu penuhi setiap hari.',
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
          hint: 'Satuan, mis. halaman atau ayat',
          style: typo.body.copyWith(color: colors.ink, fontSize: 13.5),
        ),
      ],
    );
  }
}

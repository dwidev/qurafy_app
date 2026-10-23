import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/habit.dart';
import '../../domain/habit_templates.dart';
import '../widgets/habit_icon.dart';

/// Layar form untuk membuat habit baru.
///
/// Mengembalikan [Habit] lewat `Navigator.pop(context, habit)` saat tersimpan.
/// Tata letak mengikuti §9.6: kontrol di area terang yang tenang, label
/// sentence-case, pemisah section berupa ruang (bukan kotak/garis).
class CreateHabitPage extends StatefulWidget {
  const CreateHabitPage({super.key});

  @override
  State<CreateHabitPage> createState() => _CreateHabitPageState();
}

class _CreateHabitPageState extends State<CreateHabitPage> {
  final _nameController = TextEditingController();
  final _scheduleController = TextEditingController();
  final _targetController = TextEditingController();
  final _unitController = TextEditingController();

  HabitMode _mode = HabitMode.done;
  HabitCategory _category = HabitCategory.other;
  String _iconKey = 'star';
  bool _isPinned = false;

  @override
  void dispose() {
    _nameController.dispose();
    _scheduleController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _applyTemplate(HabitTemplate t) {
    setState(() {
      _nameController.text = t.title;
      _iconKey = t.iconKey;
      _category = t.category;
      _mode = t.mode;
      _scheduleController.text = t.scheduleLabel;
      if (t.target != null) _targetController.text = '${t.target}';
      if (t.targetUnit.isNotEmpty) _unitController.text = t.targetUnit;
    });
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final target = int.tryParse(_targetController.text.trim());

    final habit = Habit(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      title: name,
      iconKey: _iconKey,
      category: _category,
      mode: _mode,
      scheduleLabel: _scheduleController.text.trim(),
      target: _mode == HabitMode.increment ? target : null,
      targetUnit: _unitController.text.trim(),
      isPinned: _isPinned,
    );

    Navigator.of(context).pop(habit);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(LucideIcons.x, color: colors.ink, size: 20.0),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Habit baru',
          style: typo.heading.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink,
            fontSize: 17.0,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: QurafySpacing.space3),
            child: TextButton(
              onPressed: _save,
              child: Text(
                'Simpan',
                style: typo.label.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space3,
            QurafySpacing.space5,
            QurafySpacing.space8,
          ),
          children: [
            _Label('Nama habit'),
            const SizedBox(height: QurafySpacing.space2),
            _Field(
              controller: _nameController,
              hint: 'mis. Tilawah Al-Qur\'an',
              prefixIcon: HabitIcon.of(_iconKey),
            ),

            const SizedBox(height: QurafySpacing.space6),
            _Label('Cara menandai selesai'),
            const SizedBox(height: QurafySpacing.space2),
            _ModeSwitch(
              mode: _mode,
              onChanged: (m) => setState(() => _mode = m),
            ),

            if (_mode == HabitMode.increment) ...[
              const SizedBox(height: QurafySpacing.space4),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _Field(
                      controller: _targetController,
                      hint: 'Target',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    flex: 3,
                    child: _Field(
                      controller: _unitController,
                      hint: 'Satuan (halaman, menit)',
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: QurafySpacing.space6),
            _Label('Jadwal'),
            const SizedBox(height: QurafySpacing.space2),
            _Field(controller: _scheduleController, hint: 'mis. Setelah Subuh'),

            const SizedBox(height: QurafySpacing.space6),
            InkWell(
              onTap: () => setState(() => _isPinned = !_isPinned),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  Icon(
                    _isPinned ? LucideIcons.pin : LucideIcons.pinOff,
                    size: 16.0,
                    color: _isPinned ? colors.accent : colors.faint,
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Text(
                      'Pin di paling atas',
                      style: typo.body.copyWith(
                        fontSize: 14.0,
                        color: colors.ink,
                      ),
                    ),
                  ),
                  Switch(
                    value: _isPinned,
                    onChanged: (v) => setState(() => _isPinned = v),
                    activeThumbColor: Colors.white,
                    activeTrackColor: colors.accent,
                  ),
                ],
              ),
            ),

            const SizedBox(height: QurafySpacing.space6),
            _Label('Mulai dari template'),
            const SizedBox(height: QurafySpacing.space3),
            _TemplateList(onPick: _applyTemplate),
          ],
        ),
      ),
    );
  }
}

/// Label field: sentence-case, `muted`, weight 600. Tanpa uppercase/tracking.
class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.typography.body.copyWith(
        fontSize: 13.0,
        fontWeight: FontWeight.w600,
        color: context.colors.muted,
      ),
    );
  }
}

/// Text field mengikuti §7.3: latar `surface` putih, border tipis `edge`,
/// radius 12. Ikon (bila ada) tipis di kiri, bukan kotak berwarna.
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? prefixIcon;
  final TextInputType? keyboardType;

  const _Field({
    required this.controller,
    required this.hint,
    this.prefixIcon,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.edge, width: 1),
      ),
      child: Row(
        children: [
          if (prefixIcon != null) ...[
            Icon(prefixIcon, size: 15.0, color: colors.faint),
            const SizedBox(width: QurafySpacing.space2),
          ],
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              cursorColor: colors.accent,
              style: typo.body.copyWith(fontSize: 14.0, color: colors.ink),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: typo.body.copyWith(
                  fontSize: 14.0,
                  color: colors.faint,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pemilih mode sebagai pill di dalam satu track `edgeSoft`: blok `surface`
/// aktif bergeser halus (pola indikator meluncur §4), bukan dua kotak terpisah.
class _ModeSwitch extends StatelessWidget {
  final HabitMode mode;
  final ValueChanged<HabitMode> onChanged;

  const _ModeSwitch({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    Widget option(HabitMode m, String label) {
      final selected = mode == m;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(m),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              border: Border.all(
                color: selected ? colors.edge : Colors.transparent,
                width: 1,
              ),
            ),
            child: Text(
              label,
              style: typo.label.copyWith(
                fontSize: 13.0,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? colors.ink : colors.muted,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        children: [
          option(HabitMode.done, 'Ceklis'),
          option(HabitMode.increment, 'Hitung jumlah'),
        ],
      ),
    );
  }
}

/// Daftar template sebagai baris list tenang (ikon + judul + plus tipis),
/// dipisah divider `edgeSoft` — bukan mosaic chip.
class _TemplateList extends StatelessWidget {
  final void Function(HabitTemplate) onPick;

  const _TemplateList({required this.onPick});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final all = [...HabitTemplates.ibadah, ...HabitTemplates.selfCare];

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < all.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: QurafySpacing.space4,
                color: colors.edgeSoft,
              ),
            InkWell(
              onTap: () => onPick(all[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: QurafySpacing.space3,
                ),
                child: Row(
                  children: [
                    Icon(
                      HabitIcon.of(all[i].iconKey),
                      size: 16.0,
                      color: colors.faint,
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Text(
                        all[i].title,
                        style: typo.body.copyWith(
                          fontSize: 13.5,
                          color: colors.body,
                        ),
                      ),
                    ),
                    Icon(LucideIcons.plus, size: 14.0, color: colors.edge),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

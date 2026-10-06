import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../bloc/group_detail/group_detail_bloc.dart';

/// Pengaturan grup — identitas grup saja: nama dan tanggal target.
///
/// Sengaja sempit dan murni "kelola grup". Privasi punya layar sendiri (bisa
/// dibuka **semua anggota**), sedangkan keluar grup punya gerbang tersendiri di
/// layar Detail. Layar ini nantinya khusus **host**.
class KhatamGroupSettingsPage extends StatelessWidget {
  final String groupId;

  const KhatamGroupSettingsPage({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupDetailBloc>(param1: groupId)
            ..add(const LoadGroupDetail()),
      child: const _GroupSettingsView(),
    );
  }
}

class _GroupSettingsView extends StatefulWidget {
  const _GroupSettingsView();

  @override
  State<_GroupSettingsView> createState() => _GroupSettingsViewState();
}

class _GroupSettingsViewState extends State<_GroupSettingsView> {
  final TextEditingController _nameController = TextEditingController();

  /// Nama yang terakhir tersimpan di cubit — acuan untuk tahu apakah kolom
  /// sudah berubah (menentukan tombol "Simpan" aktif atau tidak).
  String _savedName = '';

  /// Apakah kolom sudah diisi dari state. Hanya sekali, agar ketikan pengguna
  /// tak tertimpa tiap kali cubit memancarkan state baru.
  bool _seeded = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Menyalin nama grup ke kolom saat data pertama kali siap.
  void _seedName(String name) {
    if (_seeded) return;
    _seeded = true;
    _savedName = name;
    _nameController.text = name;
  }

  bool get _nameChanged =>
      _nameController.text.trim().isNotEmpty &&
      _nameController.text.trim() != _savedName;

  void _saveName() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    context.read<GroupDetailBloc>().add(RenameGroup(name));
    setState(() => _savedName = name);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Nama grup diperbarui.')));
  }

  Future<void> _pickTargetDate(DateTime current) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null || !mounted) return;
    // ChangeTargetDate memakai format wire `YYYY-MM-DD`.
    final wire =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    context.read<GroupDetailBloc>().add(ChangeTargetDate(wire));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tanggal target diperbarui.')));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final group = context.read<GroupDetailBloc>().state.group;
    if (group != null) _seedName(group.name);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Pengaturan grup',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<GroupDetailBloc, GroupDetailState>(
        builder: (context, state) {
          final group = state.group;
          if (group == null) return const SizedBox.shrink();

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space2,
              QurafySpacing.space4,
              QurafySpacing.space8,
            ),
            children: [
              _NameEditor(
                controller: _nameController,
                onChanged: (_) => setState(() {}),
                onSave: _nameChanged ? _saveName : null,
                onSubmitted: (_) {
                  if (_nameChanged) _saveName();
                },
              ),
              const SizedBox(height: QurafySpacing.space3),
              _SettingsTile(
                icon: LucideIcons.calendarDays,
                title: 'Tanggal target',
                subtitle: _formatDate(group.targetDate),
                trailing: Icon(
                  LucideIcons.chevronRight,
                  size: 18.0,
                  color: colors.faint,
                ),
                onTap: () => _pickTargetDate(group.targetDate),
              ),
            ],
          );
        },
      ),
    );
  }

  static const List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String _formatDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';
}

/// Kolom nama grup + tombol "Simpan" yang hanya aktif saat ada perubahan.
class _NameEditor extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSave;
  final ValueChanged<String> onSubmitted;

  const _NameEditor({
    required this.controller,
    required this.onChanged,
    required this.onSave,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space3,
        QurafySpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nama grup',
                  style: context.typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
                TextField(
                  controller: controller,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  textInputAction: TextInputAction.done,
                  maxLength: 40,
                  style: context.typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 15.0,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    counterText: '',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.only(top: 2.0),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          QfButton(
            label: 'Simpan',
            variant: QfButtonVariant.dark,
            size: QfButtonSize.sm,
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}

/// Baris pengaturan dengan ikon, judul, dan subjudul opsional.
class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space4,
            ),
            child: Row(
              children: [
                Icon(icon, size: 20.0, color: colors.muted),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2.0),
                        Text(
                          subtitle!,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

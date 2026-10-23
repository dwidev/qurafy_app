import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/widgets/buttons/qf_button.dart';
import '../../../../../core/widgets/inputs/qf_text_field.dart';
import '../../../../../core/widgets/qf_snack_bar.dart';

import '../../bloc/group_settings/group_settings_bloc.dart';

/// Pengaturan grup — identitas grup saja: nama dan tanggal target.
///
/// Sengaja sempit dan murni "kelola grup". Privasi punya layar sendiri (bisa
/// dibuka **semua anggota**), sedangkan keluar grup punya gerbang tersendiri di
/// layar Detail. Layar ini khusus **host**.
///
/// Nama & tanggal target dioper lewat rute ([groupName], [targetDate]) —
/// **bukan** dengan menyediakan `GroupDetailBloc` di sini. Layar ini hanya butuh
/// dua field yang pemanggilnya sudah tahu; memuat seluruh Detail
/// (`GET /groups/{id}`) demi itu pemborosan panggilan. Penyimpanan dikerjakan
/// [GroupSettingsBloc] lewat use case yang sama dengan Detail.
class KhatamGroupSettingsPage extends StatelessWidget {
  final String groupId;

  /// Nama grup, dioper pemanggil lewat rute. `null` → kolom mulai kosong.
  final String? groupName;

  /// Tanggal target grup (`YYYY-MM-DD`), dioper pemanggil lewat rute. `null`
  /// bila tak tersedia — pemilih tanggal jatuh ke hari ini sebagai awalan.
  final String? targetDate;

  const KhatamGroupSettingsPage({
    super.key,
    required this.groupId,
    this.groupName,
    this.targetDate,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.I<GroupSettingsBloc>(param1: groupId),
      child: _GroupSettingsView(
        initialName: groupName ?? '',
        initialTargetDate: DateTime.tryParse(targetDate ?? ''),
      ),
    );
  }
}

class _GroupSettingsView extends StatefulWidget {
  final String initialName;
  final DateTime? initialTargetDate;

  const _GroupSettingsView({
    required this.initialName,
    required this.initialTargetDate,
  });

  @override
  State<_GroupSettingsView> createState() => _GroupSettingsViewState();
}

class _GroupSettingsViewState extends State<_GroupSettingsView> {
  late final TextEditingController _nameController;

  /// Nama yang terakhir tersimpan — acuan untuk tahu apakah kolom sudah berubah
  /// (menentukan tombol "Simpan" aktif atau tidak).
  late String _savedName;

  /// Tanggal target terkini. Berubah lokal saat tersimpan, agar kartu langsung
  /// memperlihatkan nilai baru.
  late DateTime? _targetDate;

  @override
  void initState() {
    super.initState();
    _savedName = widget.initialName;
    _nameController = TextEditingController(text: widget.initialName);
    _targetDate = widget.initialTargetDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _nameChanged =>
      _nameController.text.trim().isNotEmpty &&
      _nameController.text.trim() != _savedName;

  void _saveName() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _savedName = name);
    context.read<GroupSettingsBloc>().add(SaveGroupName(name));
    FocusScope.of(context).unfocus();
    QfSnackBar.success(context, 'Nama grup diperbarui.');
  }

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    // Batas awal pemilih: hari ini, kecuali tanggal target lama sudah lebih
    // awal (mis. grup berjalan yang targetnya lewat) — pilih nilai mana pun
    // yang valid sebagai awalan.
    final current = _targetDate ?? now;
    final firstDate = current.isBefore(now) ? current : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null || !mounted) return;
    setState(() => _targetDate = picked);
    // SaveTargetDate memakai format wire `YYYY-MM-DD`.
    final wire =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    context.read<GroupSettingsBloc>().add(SaveTargetDate(wire));
    QfSnackBar.success(context, 'Tanggal target diperbarui.');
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
            fontWeight: FontWeight.w500,
            fontSize: 18.0,
          ),
        ),
      ),
      // State hanya untuk status simpan; nama/tanggal dipegang State lokal.
      body: BlocListener<GroupSettingsBloc, GroupSettingsState>(
        listener: (context, state) {
          final updated = state.updatedGroup;
          if (updated != null) {
            // Selaraskan bila server menormalkan nilai (mis. trim).
            setState(() {
              _savedName = updated.name;
              _nameController.text = updated.name;
              _targetDate = updated.targetDate;
            });
          }
        },
        child: ListView(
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
              subtitle: _targetDate == null
                  ? 'Belum ditetapkan'
                  : _formatDate(_targetDate!),
              trailing: Icon(
                LucideIcons.chevronRight,
                size: 18.0,
                color: colors.faint,
              ),
              onTap: _pickTargetDate,
            ),
          ],
        ),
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
                // Kolom nama memakai permukaan isian standar di dalam kartu
                // bergaris ini; `contentPadding` dirapatkan agar tingginya tetap
                // serasi dengan tombol "Simpan" di sebelahnya.
                QfTextField(
                  controller: controller,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  textInputAction: TextInputAction.done,
                  maxLength: 40,
                  // Kolom nama adalah field value: teks yang diketik cukup
                  // w500, dengan ukuran 15 sebagai penanda utamanya.
                  style: context.typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                    fontSize: 15.0,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 9.0,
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
                        // Teks utama baris pengaturan: hierarki lewat warna
                        // `ink` + ikon di kiri, bobot cukup w500.
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w500,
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

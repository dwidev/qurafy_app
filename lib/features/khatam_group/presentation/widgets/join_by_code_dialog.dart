import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../../domain/entities/khatam_group.dart';
import '../cubit/group_dummy_data.dart';
import 'group_mode_badge.dart';

/// Dialog "Gabung dengan kode" (`docs` §5).
///
/// Pengguna mengetik **kode unik** grup (mis. `GRP-8FA2-31KD`). Setelah kode
/// cocok, info grup muncul untuk dikonfirmasi sebelum bergabung. Tanpa API,
/// pencarian kode memakai [GroupDummyData.groupForCode].
///
/// Sajiannya dialog tengah yang ringkas — bukan bottom sheet — supaya fokus
/// pada satu isian pendek dan terasa seperti prompt cepat, bukan panel besar.
class JoinByCodeDialog extends StatefulWidget {
  const JoinByCodeDialog({super.key});

  /// Menampilkan dialog dan mengembalikan grup yang diikuti, atau `null` bila
  /// dibatalkan.
  static Future<KhatamGroup?> show(BuildContext context) {
    return showDialog<KhatamGroup>(
      context: context,
      builder: (_) => const JoinByCodeDialog(),
    );
  }

  @override
  State<JoinByCodeDialog> createState() => _JoinByCodeDialogState();
}

class _JoinByCodeDialogState extends State<JoinByCodeDialog> {
  final TextEditingController _codeController = TextEditingController();

  /// Grup hasil pencarian kode, atau `null` bila belum ada / tidak ketemu.
  KhatamGroup? _matched;

  /// Kode terakhir yang dicari, untuk membedakan "belum dicari" dari
  /// "sudah dicari tapi tidak ketemu".
  String _lastQuery = '';

  /// Perlakuan rencana pribadi. Bawaan: tetap jalan.
  bool _keepPersonalPlan = true;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  bool get _hasQuery => _lastQuery.isNotEmpty;
  bool get _notFound => _hasQuery && _matched == null;

  void _lookup() {
    final query = _codeController.text.trim();
    setState(() {
      _lastQuery = query;
      _matched = GroupDummyData.groupForCode(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Dialog(
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space5,
        vertical: QurafySpacing.space6,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420.0),
        child: SingleChildScrollView(
          child: Padding(
            padding: QurafySpacing.all5,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(onClose: () => Navigator.of(context).pop()),
                const SizedBox(height: QurafySpacing.space5),

                _FieldLabel('Kode grup'),
                const SizedBox(height: QurafySpacing.space2),
                TextField(
                  controller: _codeController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.search,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9-]')),
                    LengthLimitingTextInputFormatter(14),
                  ],
                  onSubmitted: (_) => _lookup(),
                  decoration: _inputDecoration(colors),
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  'Minta kode 8 karakter ini ke host grup.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),

                // Hasil pencarian kode.
                if (_notFound) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  const _NotFoundNotice(),
                ],
                if (_matched case final group?) ...[
                  const SizedBox(height: QurafySpacing.space5),
                  _GroupPreview(group: group),
                  const SizedBox(height: QurafySpacing.space5),
                  _PlanSection(
                    keepPersonalPlan: _keepPersonalPlan,
                    onChanged: (keep) =>
                        setState(() => _keepPersonalPlan = keep),
                  ),
                ],

                const SizedBox(height: QurafySpacing.space6),
                SizedBox(
                  width: double.infinity,
                  child: _matched == null
                      ? QfButton(
                          onPressed: _lookup,
                          variant: QfButtonVariant.dark,
                          size: QfButtonSize.lg,
                          label: 'Cari grup',
                        )
                      : QfButton(
                          onPressed: () => Navigator.of(context).pop(_matched),
                          variant: QfButtonVariant.dark,
                          size: QfButtonSize.lg,
                          label: 'Gabung grup',
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(QurafyColors colors) {
    return InputDecoration(
      hintText: 'Mis. GRP-8FA2-31KD',
      filled: true,
      fillColor: colors.surface,
      hintStyle: TextStyle(color: colors.faint, fontSize: 15.0),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14.0,
        vertical: 14.0,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: _notFound ? colors.ink : colors.edge,
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: BorderSide(
          color: _notFound ? colors.ink : colors.ink,
          width: 1.4,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onClose;

  const _Header({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gabung dengan kode',
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 18.0,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                'Masukkan kode unik grup untuk bergabung.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: QurafySpacing.space2),
        GestureDetector(
          onTap: onClose,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 32.0,
            height: 32.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.x, size: 17.0, color: colors.body),
          ),
        ),
      ],
    );
  }
}

/// Kartu ringkas grup yang ditemukan dari kode.
class _GroupPreview extends StatelessWidget {
  final KhatamGroup group;

  const _GroupPreview({required this.group});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.checkCircle2, size: 16.0, color: colors.accent),
              const SizedBox(width: 6.0),
              Text(
                'Grup ditemukan',
                style: typography.caption.copyWith(
                  color: colors.accent,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            group.name,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 16.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Row(
            children: [
              GroupModeBadge(mode: group.mode),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                '${group.memberCount} anggota',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pilihan perlakuan rencana pribadi setelah bergabung.
class _PlanSection extends StatelessWidget {
  final bool keepPersonalPlan;
  final ValueChanged<bool> onChanged;

  const _PlanSection({required this.keepPersonalPlan, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rencana pribadimu',
          style: typography.label.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        _PlanChoice(
          isSelected: keepPersonalPlan,
          title: 'Tetap jalan',
          subtitle: 'Rencana pribadimu berjalan seperti biasa di samping grup.',
          onTap: () => onChanged(true),
        ),
        const SizedBox(height: QurafySpacing.space2),
        _PlanChoice(
          isSelected: !keepPersonalPlan,
          title: 'Jeda',
          subtitle: 'Hentikan sementara rencana pribadimu.',
          onTap: () => onChanged(false),
        ),
        const SizedBox(height: QurafySpacing.space3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.info, size: 14.0, color: colors.muted),
            const SizedBox(width: 6.0),
            Expanded(
              child: Text(
                'Menjeda rencana pribadimu akan dihitung sebagai jeda dan '
                'memakai kuota jeda paketmu.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlanChoice extends StatelessWidget {
  final bool isSelected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PlanChoice({
    required this.isSelected,
    required this.title,
    required this.subtitle,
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
        padding: QurafySpacing.all3,
        decoration: BoxDecoration(
          color: isSelected ? colors.accentSoft : colors.surface,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: isSelected ? colors.accent : colors.edge,
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isSelected ? LucideIcons.checkCircle2 : LucideIcons.circle,
              size: 18.0,
              color: isSelected ? colors.accent : colors.faint,
            ),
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
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundNotice extends StatelessWidget {
  const _NotFoundNotice();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: QurafySpacing.all3,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: 14.0, color: colors.muted),
          const SizedBox(width: 6.0),
          Expanded(
            child: Text(
              'Kode tidak dikenali. Periksa kembali, atau minta kode baru ke '
              'host.',
              style: typography.caption.copyWith(
                color: colors.body,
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

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return Text(
      text,
      style: typography.label.copyWith(
        color: colors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 13.5,
      ),
    );
  }
}

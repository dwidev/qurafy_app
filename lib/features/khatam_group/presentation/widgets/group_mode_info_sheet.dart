import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../../domain/entities/khatam_group.dart';

/// Sheet penjelasan **cara kerja** satu mode Khatam Bareng.
///
/// Murni informasi — tidak ada aksi membuat grup di sini. Tombol "Buat grup"
/// hidup di layar pembuka, supaya menekan baris mode hanya berarti "jelaskan",
/// bukan "buatkan". Sumber isi: `docs/khatam-group-ui.md` §4, §6, §8.
class GroupModeInfoSheet extends StatelessWidget {
  final KhatamGroupMode mode;

  const GroupModeInfoSheet({super.key, required this.mode});

  static Future<void> show(BuildContext context, KhatamGroupMode mode) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GroupModeInfoSheet(mode: mode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spec = _ModeInfo.of(mode);

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: QurafySpacing.all4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 32.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(100.0),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space5),

              // Kepala: ikon mode + judul + tagline.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44.0,
                    height: 44.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusLg,
                      ),
                    ),
                    child: Icon(spec.icon, size: 22.0, color: colors.accent),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mode.label,
                          style: typography.heading.copyWith(
                            color: colors.ink,
                            fontSize: 19.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3.0),
                        Text(
                          spec.tagline,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: QurafySpacing.space6),
              _SectionLabel('CARA KERJANYA'),
              const SizedBox(height: QurafySpacing.space3),

              // Langkah-langkah bernomor — tall-less rows, garis pemisah tipis.
              for (var i = 0; i < spec.steps.length; i++) ...[
                _StepRow(index: i + 1, text: spec.steps[i]),
                if (i != spec.steps.length - 1)
                  const SizedBox(height: QurafySpacing.space3),
              ],

              const SizedBox(height: QurafySpacing.space6),
              _HighlightNote(icon: spec.noteIcon, text: spec.note),

              const SizedBox(height: QurafySpacing.space4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.info, size: 14.0, color: colors.muted),
                  const SizedBox(width: 6.0),
                  Expanded(
                    child: Text(
                      'Mode terkunci setelah grup dibuat — pilih dengan tenang.',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: QurafySpacing.space6),
              SizedBox(
                width: double.infinity,
                child: QfButton(
                  onPressed: () => Navigator.of(context).pop(),
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  label: 'Mengerti',
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return Text(
      text,
      style: typography.caption.copyWith(
        color: colors.faint,
        fontSize: 10.0,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.8,
      ),
    );
  }
}

/// Satu langkah: lingkaran nomor + teks.
class _StepRow extends StatelessWidget {
  final int index;
  final String text;

  const _StepRow({required this.index, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22.0,
          height: 22.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.edgeSoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$index',
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: Text(
              text,
              style: typography.body.copyWith(
                color: colors.body,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Sorotan kecil: "cocok untuk" / catatan khas mode.
class _HighlightNote extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HighlightNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: QurafySpacing.all3,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              text,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Isi penjelasan tiap mode: tagline, langkah, catatan.
class _ModeInfo {
  final IconData icon;
  final String tagline;
  final List<String> steps;
  final IconData noteIcon;
  final String note;

  const _ModeInfo({
    required this.icon,
    required this.tagline,
    required this.steps,
    required this.noteIcon,
    required this.note,
  });

  static _ModeInfo of(KhatamGroupMode mode) {
    switch (mode) {
      case KhatamGroupMode.estafet:
        return const _ModeInfo(
          icon: LucideIcons.repeat2,
          tagline: 'Bacaan dibagi rata, dibaca bergiliran.',
          steps: [
            'Target khatam dibagi jadi beberapa bagian, satu bagian per giliran.',
            'Urutan giliran tersusun otomatis dan adil — kamu membaca saat '
                'bagianmu tiba.',
            'Bagian yang kosong bisa diambil anggota lain lewat relay, supaya '
                'irama tetap jalan.',
          ],
          noteIcon: LucideIcons.clock,
          note:
              'Cocok untuk keluarga atau teman yang ingin menuntaskan satu '
              'khatam penuh tanpa semua orang membaca di waktu yang sama.',
        );
      case KhatamGroupMode.bersama:
        return const _ModeInfo(
          icon: LucideIcons.usersRound,
          tagline: 'Satu bagian yang sama, dibaca bersama.',
          steps: [
            'Kalian sepakat pada satu rentang, mis. Juz 30.',
            'Semua anggota membaca bagian yang sama — tanpa giliran, tanpa '
                'urutan.',
            'Kemajuan dihitung sebagai satu angka kelompok: "M dari N" sudah '
                'selesai.',
          ],
          noteIcon: LucideIcons.target,
          note:
              'Cocok untuk kelompok yang ingin berjalan beriringan pada '
              'bagian yang sama, mis. satu juz per pekan.',
        );
    }
  }
}

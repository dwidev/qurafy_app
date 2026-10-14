import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';

/// Dialog konfirmasi hapus grup dengan gerbang mengetik "hapus".
class DeleteGroupDialog extends StatefulWidget {
  final String groupName;

  const DeleteGroupDialog({super.key, required this.groupName});

  @override
  State<DeleteGroupDialog> createState() => _DeleteGroupDialogState();
}

class _DeleteGroupDialogState extends State<DeleteGroupDialog> {
  final TextEditingController _controller = TextEditingController();

  /// Kata kunci yang harus diketik persis (tanpa peduli huruf besar/kecil).
  static const String _keyword = 'hapus';

  bool get _canConfirm => _controller.text.trim().toLowerCase() == _keyword;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    const destructiveColor = Color(0xFFEF4444);

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      title: Text(
        'Hapus grup permanen?',
        style: typography.heading.copyWith(
          color: colors.ink,
          fontSize: 17.0,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Grup "${widget.groupName}" akan dihapus untuk semua anggota. '
            'Tindakan ini tidak bisa dibatalkan.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text.rich(
            TextSpan(
              text: 'Ketik ',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
              ),
              children: [
                TextSpan(
                  text: _keyword,
                  style: typography.caption.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const TextSpan(text: ' untuk mengonfirmasi.'),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          TextField(
            controller: _controller,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_canConfirm) Navigator.of(context).pop(true);
            },
            style: typography.body.copyWith(color: colors.ink, fontSize: 14.0),
            decoration: InputDecoration(
              isDense: true,
              hintText: _keyword,
              hintStyle: typography.body.copyWith(
                color: colors.faint,
                fontSize: 14.0,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
                vertical: QurafySpacing.space3,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(color: colors.edge, width: 1.0),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(color: colors.edge, width: 1.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                borderSide: BorderSide(
                  color: _canConfirm ? destructiveColor : colors.accent,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            'Batal',
            style: typography.label.copyWith(
              color: colors.body,
              fontWeight: FontWeight.w500,
              fontSize: 14.0,
            ),
          ),
        ),
        TextButton(
          // Aktif hanya setelah kata kunci diketik tepat.
          onPressed: _canConfirm ? () => Navigator.of(context).pop(true) : null,
          child: Text(
            'Hapus permanen',
            style: typography.label.copyWith(
              color: _canConfirm ? destructiveColor : colors.faint,
              fontWeight: FontWeight.w600,
              fontSize: 14.0,
            ),
          ),
        ),
      ],
    );
  }
}

/// Satu baris catatan tenang saat bagian tidak punya isi.
class QuietNote extends StatelessWidget {
  final String text;

  const QuietNote(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Text(
      text,
      style: typography.caption.copyWith(color: colors.faint, fontSize: 12.5),
    );
  }
}

/// Tautan masuk ke papan giliran (timeline lengkap).
///
/// Satu baris penuh dengan judul tenang dan tanda panah; menegaskan bahwa ini
/// pintu ke halaman lain, bukan aksi baca.
class SeeAllRow extends StatelessWidget {
  final VoidCallback onTap;

  const SeeAllRow({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        child: Row(
          children: [
            Icon(LucideIcons.calendarClock, size: 16.0, color: colors.body),
            const SizedBox(width: 9.0),
            Expanded(
              child: Text(
                'Lihat semua giliran',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.0,
                ),
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 17.0, color: colors.faint),
          ],
        ),
      ),
    );
  }
}

/// Label seksi kecil di atas kertas: kalimat biasa, tenang, tanpa huruf besar
/// semua. Bertindak sebagai pemisah halus, bukan judul yang berteriak.
///
/// [trailing] adalah teks tenang di kanan, mis. jumlah anggota.
class SectionLabel extends StatelessWidget {
  final String title;
  final String? trailing;

  const SectionLabel({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 13.0,
              letterSpacing: 0.0,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: QurafySpacing.space3),
          Text(
            trailing!,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 12.0,
            ),
          ),
        ],
      ],
    );
  }
}

/// Baris pengaturan polos: ikon, judul + subjudul, chevron. Tanpa kotak.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  /// Menandai aksi berbahaya (mis. hapus permanen): ikon & label diberi warna
  /// merah agar tak terlewat, tapi tetap satu baris tenang — bukan tombol
  /// merah besar yang meneriakkan bahaya.
  final bool danger;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;
    const destructiveColor = Color(0xFFEF4444);

    final iconColor = danger ? destructiveColor : colors.body;
    final labelColor = danger ? destructiveColor : colors.ink;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: QurafySpacing.space3,
            horizontal: QurafySpacing.space1,
          ),
          child: Row(
            children: [
              Icon(icon, size: 19.0, color: iconColor),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: typography.body.copyWith(
                        color: labelColor,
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
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Icon(LucideIcons.chevronRight, size: 18.0, color: colors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Catatan grup arsip beserta jalan memulihkannya.
class ArchivedNote extends StatelessWidget {
  final VoidCallback onRestore;

  const ArchivedNote({super.key, required this.onRestore});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: QurafySpacing.all3,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.archive, size: 16.0, color: colors.muted),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                'Grup ini terarsip',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            'Riwayat bacaan tetap tersimpan. Pulihkan untuk melanjutkan bareng lagi.',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          TextButton(
            onPressed: onRestore,
            style: TextButton.styleFrom(
              foregroundColor: colors.ink,
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
                vertical: QurafySpacing.space2,
              ),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: colors.edge, width: 1.0),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              ),
            ),
            child: Text(
              'Pulihkan grup',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keadaan memuat: kerangka bertahap yang mengikuti susunan akhir.
class DetailLoading extends StatelessWidget {
  const DetailLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget block(double height, double radius) => Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Container(
      color: colors.paper,
      child: ListView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + QurafySpacing.space3,
          left: QurafySpacing.space5,
          right: QurafySpacing.space5,
        ),
        children: [
          // Header: judul + meta.
          block(30.0, QurafySpacing.radiusLg),
          const SizedBox(height: 8.0),
          block(16.0, QurafySpacing.radiusLg),
          const SizedBox(height: QurafySpacing.space6),
          // Baris angka.
          block(44.0, QurafySpacing.radiusLg),
          const SizedBox(height: QurafySpacing.space6),
          // Hero.
          block(190.0, 20.0),
          const SizedBox(height: QurafySpacing.space6),
          // Daftar anggota.
          block(60.0, QurafySpacing.radiusLg),
        ],
      ),
    );
  }
}

/// Keadaan galat: pesan tenang + tombol "Coba lagi".
///
/// Dipakai saat pemuatan detail grup gagal dan tak ada data lama untuk
/// ditampilkan — menggantikan kerangka memuat yang akan menggantung selamanya.
class DetailError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const DetailError({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      color: colors.paper,
      child: Center(
        child: Padding(
          padding: QurafySpacing.all5,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(LucideIcons.cloudOff, size: 40.0, color: colors.faint),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                'Gagal memuat grup',
                textAlign: TextAlign.center,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 17.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                message,
                textAlign: TextAlign.center,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 14.0,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: QurafySpacing.space5),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space5,
                    vertical: QurafySpacing.space3,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.rotateCcw,
                      size: 17.0,
                      color: colors.paper,
                    ),
                    const SizedBox(width: 9.0),
                    Text(
                      'Coba lagi',
                      style: typography.body.copyWith(
                        color: colors.paper,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

/// Kartu pengelompok baris pengaturan pada layar pengingat.
///
/// Gaya "iOS Settings modern": satu kartu membungkus beberapa baris. Pemisah
/// antar baris **memudar** — tegas di kiri lalu menghilang ke kanan — sehingga
/// daftar terasa menyatu sebagai satu blok, bukan tabel bergaris. Dengan
/// [dividerIndent], pemisah dimulai sejajar tepi teks judul.
///
/// Kartu ini khusus layar ini, jadi tinggal di folder fitur.
class ReminderSectionCard extends StatelessWidget {
  final List<Widget> children;

  /// Jarak indentasi kiri pemisah. Isi `0` untuk pemisah penuh.
  final double dividerIndent;

  const ReminderSectionCard({
    super.key,
    required this.children,
    this.dividerIndent = 0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfSurfaceCard(
      radius: 18,
      shadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              _FadingDivider(color: colors.edgeSoft, indent: dividerIndent),
            children[index],
          ],
        ],
      ),
    );
  }
}

/// Garis pemisah yang memudar ke kanan — bukan garis penuh seragam.
class _FadingDivider extends StatelessWidget {
  final Color color;
  final double indent;

  const _FadingDivider({required this.color, required this.indent});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color,
              color.withValues(alpha: 0.35),
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Judul kelompok di atas kartu.
///
/// Tenang dan tegas: huruf kecil, warna redup, jarak atas lega dari kelompok
/// sebelumnya. Tanpa huruf kapital semua dan tanpa ikon.
class ReminderSectionHeader extends StatelessWidget {
  final String title;

  const ReminderSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(
        left: QurafySpacing.space1,
        bottom: QurafySpacing.space2,
      ),
      child: Text(
        title,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontWeight: FontWeight.w600,
          fontSize: 13,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

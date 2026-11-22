import 'package:flutter/material.dart';

import 'colors.dart';

/// Palet kertas mushaf: warna kertas, tinta huruf, dan bingkai/ornamen.
///
/// Terpisah dari [QurafyColors] aplikasi karena tema mushaf hanya mengubah
/// halaman baca, bukan chrome aplikasi di sekitarnya. Saat dipasang lewat
/// [wrap], token turunan (aksen pucat, garis, teks samar) diturunkan dari
/// ketiga warna ini supaya ornamen tetap menyatu dengan kertasnya.
class MushafTheme {
  final String id;
  final String label;
  final Color paper;
  final Color ink;
  final Color frame;

  /// Warna sapuan kata yang sedang diputar. Dibedakan dari [frame] karena
  /// ornamen boleh kalem, sedangkan teks berjalan harus tetap tegas di atas
  /// kertasnya. Bila null, memakai [frame].
  final Color? flow;

  /// Khusus pelanggan Pro. Tema gratis tetap bisa dipakai semua orang.
  final bool pro;

  const MushafTheme({
    required this.id,
    required this.label,
    required this.paper,
    required this.ink,
    required this.frame,
    this.flow,
    this.pro = false,
  });

  Color get flowColor => flow ?? frame;

  QurafyColors applyTo(QurafyColors base) {
    return base.copyWith(
      paper: paper,
      surface: paper,
      ink: ink,
      body: ink,
      muted: ink.withValues(alpha: 0.62),
      faint: ink.withValues(alpha: 0.45),
      edgeSoft: frame.withValues(alpha: 0.16),
      accent: frame,
      accentDeep: frame,
      accentSoft: Color.alphaBlend(frame.withValues(alpha: 0.14), paper),
      accentFaint: Color.alphaBlend(frame.withValues(alpha: 0.08), paper),
    );
  }

  /// Bungkus subtree halaman mushaf dengan palet ini. Widget di dalamnya tetap
  /// memakai `context.colors` s eperti biasa.
  Widget wrap(BuildContext context, Widget child) {
    final theme = Theme.of(context);
    final base = theme.extension<QurafyColors>() ?? QurafyColors.light;

    return Theme(
      data: theme.copyWith(
        extensions: [
          for (final extension in theme.extensions.values)
            if (extension is! QurafyColors) extension,
          applyTo(base),
        ],
      ),
      child: child,
    );
  }
}

/// Tema bawaan: putih bersih, tinta hitam, bingkai hijau.
const MushafTheme mushafClassicTheme = MushafTheme(
  id: 'classic',
  label: 'Putih',
  paper: Color(0xFFFFFFFF),
  ink: Color(0xFF0A0A0A),
  frame: Color(0xFF16A34A),
  flow: Color(0xFF16A34A),
);

/// Empat tema bawaan; urutannya juga urutan tampil di preferensi bacaan.
const List<MushafTheme> mushafThemes = [
  mushafClassicTheme,
  MushafTheme(
    id: 'zaitun',
    label: 'Zaitun',
    paper: Color(0xFFF0F3EA),
    ink: Color(0xFF2F3A2F),
    frame: Color(0xFF728C63),
    flow: Color(0xFF2F7D32),
  ),
  MushafTheme(
    id: 'krem',
    label: 'Krem',
    paper: Color(0xFFF8F1E3),
    ink: Color(0xFF43362A),
    frame: Color(0xFFB08D57),
    flow: Color(0xFFA9611C),
    pro: true,
  ),
  MushafTheme(
    id: 'gading',
    label: 'Gading',
    paper: Color(0xFFF5F0E1),
    ink: Color(0xFF3E3A2E),
    frame: Color(0xFFA68A4E),
    flow: Color(0xFF9C6A12),
    pro: true,
  ),
  MushafTheme(
    id: 'sutra',
    label: 'Sutra',
    paper: Color(0xFFF7EDE7),
    ink: Color(0xFF4A3730),
    frame: Color(0xFFB08968),
    flow: Color(0xFFAC5636),
    pro: true,
  ),
  MushafTheme(
    id: 'zamrud',
    label: 'Zamrud',
    paper: Color(0xFF0F2A22),
    ink: Color(0xFFF2EAD9),
    frame: Color(0xFFC6A664),
    flow: Color(0xFF6FE3A1),
    pro: true,
  ),
  MushafTheme(
    id: 'marun',
    label: 'Marun',
    paper: Color(0xFF2A1418),
    ink: Color(0xFFF4E9DC),
    frame: Color(0xFFD4AF6A),
    flow: Color(0xFFF0A98B),
    pro: true,
  ),
  MushafTheme(
    id: 'nila',
    label: 'Nila',
    paper: Color(0xFF101A2B),
    ink: Color(0xFFF1E9D8),
    frame: Color(0xFFBB9A5E),
    flow: Color(0xFF8FC3FF),
    pro: true,
  ),
];

/// Tema untuk [id]; tema bawaan bila kosong atau tidak dikenal.
MushafTheme mushafThemeById(String? id) {
  for (final theme in mushafThemes) {
    if (theme.id == id) return theme;
  }
  return mushafThemes.first;
}

/// Apakah tema ini khusus pelanggan Pro.
bool isProMushafTheme(String? id) => mushafThemeById(id).pro;

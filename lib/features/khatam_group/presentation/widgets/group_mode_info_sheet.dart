import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/widgets/qf_info_dialog.dart';
import '../../domain/entities/khatam_group.dart';

/// Penjelasan **cara kerja** satu mode Khatam Bareng — popup informasi.
///
/// Murni informasi: tidak ada aksi membuat grup di sini, supaya menekan baris
/// mode hanya berarti "jelaskan", bukan "buatkan". Bentuknya sengaja memakai
/// [QfInfoDialog] yang sama dengan info metode membaca di sesi baca — judul
/// berikon + deret blok (heading + body) + tombol Tutup. Sumber isi:
/// `docs/khatam-group-ui.md` §4, §6, §8.
class GroupModeInfoSheet {
  GroupModeInfoSheet._();

  static Future<void> show(BuildContext context, KhatamGroupMode mode) {
    final spec = _ModeInfo.of(mode);
    return QfInfoDialog.show(
      context: context,
      title: mode.label,
      icon: spec.icon,
      sections: [
        QfInfoSection(spec.tagline),
        QfInfoSection(spec.steps.join('\n\n'), heading: 'Cara kerjanya'),
        QfInfoSection(spec.note, heading: 'Kapan memilih ini'),
        const QfInfoSection(
          'Mode terkunci setelah grup dibuat — tidak bisa diganti.',
        ),
      ],
    );
  }
}

/// Isi penjelasan tiap mode: ikon, tagline, langkah, catatan.
class _ModeInfo {
  final IconData icon;
  final String tagline;
  final List<String> steps;
  final String note;

  const _ModeInfo({
    required this.icon,
    required this.tagline,
    required this.steps,
    required this.note,
  });

  static _ModeInfo of(KhatamGroupMode mode) {
    switch (mode) {
      case KhatamGroupMode.estafet:
        return const _ModeInfo(
          icon: LucideIcons.repeat2,
          tagline: 'Bacaan dibagi rata — tiap orang bagiannya sendiri.',
          steps: [
            'Seluruh Al-Qur\'an dibagi jadi beberapa porsi, satu porsi untuk '
                'tiap anggota.',
            'Setiap porsi punya jadwalnya sendiri — kamu membaca bagianmu kapan '
                'saja di rentang waktunya, tak perlu menunggu giliran orang lain.',
            'Beberapa anggota bisa membaca di hari yang sama, karena bagiannya '
                'berbeda. Porsi yang kosong bisa diambil anggota lain lewat relay.',
          ],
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
            'Semua anggota membaca bagian yang sama — tanpa pembagian porsi, '
                'tanpa giliran.',
            'Kemajuan dihitung sebagai satu angka kelompok: berapa anggota '
                'sudah menuntaskan bacaan hari itu dari total anggota.',
          ],
          note:
              'Cocok untuk kelompok yang ingin berjalan beriringan pada '
              'bagian yang sama, mis. satu juz per pekan.',
        );
    }
  }
}

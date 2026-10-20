import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/widgets/qf_info_dialog.dart';

/// Tampilkan dialog info "Bagian terbuka" — **satu fungsi** yang dipakai oleh
/// detail grup dan papan giliran, supaya judul & wording tak pernah melenceng.
Future<void> showOpenRelayInfo(BuildContext context) {
  return QfInfoDialog.show(
    context: context,
    title: 'Bagian terbuka',
    icon: LucideIcons.info,
    sections: const [
      QfInfoSection(
        'Bagian terbuka adalah porsi bacaan yang belum dipegang oleh '
        'anggota mana pun, sehingga siapa saja bisa membantu membacanya.',
      ),
      QfInfoSection(
        'Bagian menjadi terbuka saat belum ada pemegangnya (misalnya '
        'anggota keluar dari grup) atau saat porsinya terlewat dan belum '
        'selesai dibaca sampai tenggat harinya.',
      ),
      QfInfoSection(
        'Membagikan seluruh bagian terbuka hari esok kepada seluruh '
        'anggota aktif, menyesuaikan jumlah porsi dengan anggota yang '
        'masih bergabung.',
        heading: 'Susun ulang',
      ),
    ],
  );
}

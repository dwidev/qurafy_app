import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_segmented_tabs.dart';

/// Pemilih mode baca: per ayat, atau per halaman (mushaf).
///
/// Memakai tab slider baku [QfSegmentedTabs] — bentuk yang sama dengan pemilih
/// mode di layar lain — supaya penanda meluncur dan bahannya satu dengan
/// kontrol pilihan lainnya (dulu di sini penanda hanya berganti warna di
/// tempat, dengan track datar).
class ReaderModeSelector extends StatelessWidget {
  final String currentMode;
  final ValueChanged<String> onModeChanged;

  /// Saat `false`, pilihan ditampilkan tetapi tidak bisa diubah. Dipakai
  /// preferensi yang dibuka dari dalam pembaca: mode sudah ditentukan halaman
  /// yang sedang terbuka.
  final bool enabled;

  const ReaderModeSelector({
    super.key,
    required this.currentMode,
    required this.onModeChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final isMushaf = currentMode == 'mushaf' || currentMode == 'page';

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: IgnorePointer(
        ignoring: !enabled,
        child: QfSegmentedTabs(
          labels: [
            context.l10n.settingsReaderModeVerse,
            context.l10n.settingsReaderModeMushaf,
          ],
          icons: const [LucideIcons.list, LucideIcons.bookOpen],
          selectedIndex: isMushaf ? 1 : 0,
          onChanged: (index) => onModeChanged(index == 1 ? 'mushaf' : 'verse'),
        ),
      ),
    );
  }
}

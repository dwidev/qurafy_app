import 'package:flutter/material.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';

/// Satu alat di bar bawah layar kartu bagikan.
class ShareCardTool {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Alat yang panelnya sedang terbuka — ikon dan labelnya naik ke `accent`.
  final bool active;

  const ShareCardTool({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });
}

/// Tinggi bar alat tanpa inset bawah — dipakai halaman untuk ukuran panel
/// minimum saat tertutup.
const double kShareCardToolBarHeight = 64.0;

/// Baris alat di bawah pratinjau kartu: Rasio, Font, Latar, Isi.
///
/// Tiap alat membuka panel setelan di bawah baris ini, jadi pratinjau ikut
/// terdorong naik.
class ShareCardToolBar extends StatelessWidget {
  final List<ShareCardTool> tools;

  const ShareCardToolBar({super.key, required this.tools});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space2,
          vertical: 6.0,
        ),
        child: Row(
          children: [
            for (final tool in tools)
              Expanded(
                child: InkWell(
                  onTap: tool.onTap,
                  borderRadius: BorderRadius.circular(12.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tool.icon,
                          size: 18.0,
                          color: tool.active ? colors.accent : colors.ink,
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          tool.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            fontSize: 9.5,
                            color: tool.active ? colors.accent : colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

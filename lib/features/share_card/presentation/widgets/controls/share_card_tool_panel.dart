import 'package:flutter/material.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';

/// Bingkai panel alat: judul & tombol tutup tetap, isi digulir.
///
/// Isi panel alat: judul, tombol tutup, dan setelan. Pembungkus gulirnya milik
/// sheet, jadi geseran bisa menaikkan panel sekaligus menggulir setelan.
class ShareCardToolPanel extends StatelessWidget {
  final String title;
  final VoidCallback onClose;
  final Widget child;

  const ShareCardToolPanel({
    super.key,
    required this.title,
    required this.onClose,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space6,
        QurafySpacing.space2,
        QurafySpacing.space6,
        QurafySpacing.space4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: QurafySpacing.space2),
          Text(
            title,
            style: typography.label.copyWith(fontSize: 12.5, color: colors.ink),
          ),
          const SizedBox(height: QurafySpacing.space2),
          child,
        ],
      ),
    );
  }
}

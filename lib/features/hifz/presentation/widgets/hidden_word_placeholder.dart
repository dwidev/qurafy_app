import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

/// Tempat kata yang disembunyikan, berupa garis dengan lebar kira-kira sesuai
/// panjang kata.
///
/// Ketuk pertama menampilkan huruf pertama, ketuk kedua menampilkan kata utuh
/// (transisi ke [WordChip] ditangani controller). Bila [onTap] null, placeholder
/// tidak merespons sentuhan.
class HiddenWordPlaceholder extends StatelessWidget {
  final String text;

  /// 0 = tersembunyi penuh, 1 = tampilkan huruf pertama.
  final int revealStep;
  final double fontSize;
  final VoidCallback? onTap;

  const HiddenWordPlaceholder({
    super.key,
    required this.text,
    required this.revealStep,
    required this.fontSize,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = _estimateWidth(text);

    final Widget content = revealStep >= 1
        ? Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.rtl,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _firstLetter,
                textDirection: TextDirection.rtl,
                style: context.typography.arabic.copyWith(
                  fontSize: fontSize,
                  color: colors.muted,
                ),
              ),
              const SizedBox(width: 5.0),
              Padding(
                padding: EdgeInsets.only(bottom: fontSize * 0.28),
                child: _dash(colors, 22.0),
              ),
            ],
          )
        : _dash(colors, width);

    return Semantics(
      button: onTap != null,
      label: context.l10n.hifzHiddenWord,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: fontSize * 1.7,
          child: Align(alignment: Alignment.bottomCenter, child: content),
        ),
      ),
    );
  }

  String get _firstLetter => text.isNotEmpty ? text.substring(0, 1) : '';

  double _estimateWidth(String word) =>
      (8.0 + word.length * 9.0).clamp(40.0, 72.0);

  Widget _dash(QurafyColors colors, double width) {
    return Container(
      width: width,
      height: 2.5,
      decoration: BoxDecoration(
        color: colors.edge,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
    );
  }
}

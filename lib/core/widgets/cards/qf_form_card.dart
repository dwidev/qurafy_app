import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Kartu pembungkus satu kelompok isian di halaman form.
///
/// Permukaan `surface`, radius 20, tanpa border keras, bayangan sangat halus —
/// bahasa visual yang sama dengan layar Buat Rencana Khatam dan Habit Baru.
class QfFormCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<Widget> children;

  const QfFormCard({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 18.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: context.theme.brightness == Brightness.dark ? 0.28 : 0.045,
            ),
            blurRadius: 20.0,
            offset: const Offset(0.0, 8.0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: typo.body.copyWith(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                    color: colors.ink,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          ...children,
        ],
      ),
    );
  }
}

/// Garis pemisah tipis antar-isian di dalam [QfFormCard].
///
/// Bukan divider penuh: hanya `edgeSoft` setinggi 1px dengan jarak vertikal,
/// supaya dua isian terbaca sebagai satu kelompok, bukan dua blok terpisah.
class QfCardDivider extends StatelessWidget {
  const QfCardDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
      child: Container(
        height: 1.0,
        color: colors.edgeSoft.withValues(alpha: 0.85),
      ),
    );
  }
}

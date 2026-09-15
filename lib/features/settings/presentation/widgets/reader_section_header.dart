import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class ReaderSectionHeader extends StatelessWidget {
  final String title;

  const ReaderSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: typography.caption.copyWith(
          color: colors.faint,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
          fontSize: 11.0,
        ),
      ),
    );
  }
}

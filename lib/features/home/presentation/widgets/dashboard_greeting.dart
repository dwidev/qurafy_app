import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class DashboardGreeting extends StatelessWidget {
  final bool isDarkBg;

  const DashboardGreeting({super.key, required this.isDarkBg});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Assalamu\'alaikum,',
          style: typography.body.copyWith(
            color: isDarkBg ? colors.ink.withAlpha(150) : colors.ink,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Fahmi',
          style: typography.fontVoice.copyWith(
            color: isDarkBg ? colors.ink.withAlpha(150) : colors.ink,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

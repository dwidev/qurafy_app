import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Kartu pengelompok baris pengaturan pada layar pemberitahuan.
///
/// Kartu ini khusus layar ini, jadi tinggal di folder fitur — `ReminderSectionCard`
/// milik fitur reminders tidak diimpor lintas-feature.
class NotificationSectionCard extends StatelessWidget {
  final List<Widget> children;

  const NotificationSectionCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              Divider(color: colors.edgeSoft, height: 1, thickness: 1),
            children[index],
          ],
        ],
      ),
    );
  }
}

/// Judul kelompok di atas kartu, memakai gaya yang sama dengan layar
/// pengaturan lain.
class NotificationSectionHeader extends StatelessWidget {
  final String title;

  const NotificationSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(left: QurafySpacing.space1),
      child: Text(
        title,
        style: typography.caption.copyWith(
          color: colors.faint,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

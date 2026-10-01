import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../preview/khatam_archive_preview_data.dart';

class KhatamArchiveCard extends StatelessWidget {
  const KhatamArchiveCard({
    super.key,
    required this.archive,
    required this.onTap,
  });

  final KhatamArchivePreview archive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final startDate = DateFormat(
      'd MMM yyyy',
      'id_ID',
    ).format(DateTime.parse(archive.startDate));
    final completedDate = DateFormat(
      'd MMM yyyy',
      'id_ID',
    ).format(DateTime.parse(archive.completedAt).toLocal());

    return Semantics(
      button: true,
      label: 'Buka arsip ${archive.title}',
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          child: Container(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            decoration: BoxDecoration(
              border: Border.all(color: colors.edgeSoft),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        archive.title,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 16.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      color: colors.faint,
                      size: 18.0,
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  '$startDate — $completedDate',
                  style: typography.caption.copyWith(color: colors.muted),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Wrap(
                  spacing: QurafySpacing.space4,
                  runSpacing: QurafySpacing.space2,
                  children: [
                    _ArchiveFact(
                      icon: LucideIcons.calendarDays,
                      label: '${archive.totalDays} hari',
                    ),
                    _ArchiveFact(
                      icon: LucideIcons.bookOpen,
                      label: '${archive.pagesRead} halaman',
                    ),
                    _ArchiveFact(
                      icon: LucideIcons.bookMarked,
                      label: archive.startingSurahName,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArchiveFact extends StatelessWidget {
  const _ArchiveFact({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14.0, color: colors.faint),
        const SizedBox(width: QurafySpacing.space1),
        Text(label, style: typography.caption.copyWith(color: colors.body)),
      ],
    );
  }
}

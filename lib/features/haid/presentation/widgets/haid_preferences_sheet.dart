import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_preview_store.dart';
import 'haid_palette.dart';

/// Membuka bottom sheet preferensi notifikasi dan pemberitahuan bacaan siklus
/// dengan aksen blush lembut serta sakelar aktif hijau sesuai brand Qurafy.
Future<void> showHaidPreferencesSheet(BuildContext context) {
  final colors = context.colors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
    ),
    builder: (_) => const HaidPreferencesSheet(),
  );
}

/// Baris pintu masuk menuju pengaturan notifikasi & pemberitahuan bacaan.
class HaidPreferencesEntryCard extends StatelessWidget {
  final HaidPreviewStore store;
  final VoidCallback onTap;

  const HaidPreferencesEntryCard({
    super.key,
    required this.store,
    required this.onTap,
  });

  String _summaryText(BuildContext context) {
    final l10n = context.l10n;
    if (store.remindersEnabled && store.quranNoticeEnabled) {
      return l10n.haidPreferencesAllOn;
    }
    if (store.remindersEnabled) return l10n.haidPreferencesReminderOnly;
    if (store.quranNoticeEnabled) return l10n.haidPreferencesQuranOnly;
    return l10n.haidPreferencesAllOff;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);

    return QfSurfaceCard(
      radius: 18.0,
      border: Border.all(color: palette.roseBorder, width: 1.0),
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40.0),
        child: Row(
          children: [
            Container(
              width: 38.0,
              height: 38.0,
              decoration: BoxDecoration(
                color: palette.roseSoft,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Icon(
                LucideIcons.slidersHorizontal,
                size: 16.0,
                color: palette.roseInk,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.haidPreferencesTitle,
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    _summaryText(context),
                    style: typography.caption.copyWith(
                      color: palette.roseMuted,
                      fontSize: 12.0,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              l10n.haidPreferencesAction,
              style: typography.label.copyWith(
                color: palette.roseMuted,
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: QurafySpacing.space1),
            Icon(
              LucideIcons.chevronRight,
              size: 16.0,
              color: palette.roseMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Sheet preferensi siklus dengan sakelar aktif hijau (`colors.accent`) untuk
/// pengingat siklus dan pemberitahuan bacaan, dilengkapi catatan sinkronisasi
/// akun yang aman dan privat.
class HaidPreferencesSheet extends StatelessWidget {
  const HaidPreferencesSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final store = HaidPreviewStore.instance;

    return SafeArea(
      top: false,
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space5,
              QurafySpacing.space3,
              QurafySpacing.space5,
              QurafySpacing.space6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: palette.roseBorder,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusPill,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.haidPreferencesTitle,
                        style: typography.heading.copyWith(
                          color: colors.ink,
                          fontSize: 18.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.haidCloseSheet,
                      onPressed: () => Navigator.of(context).pop(),
                      constraints: const BoxConstraints(
                        minWidth: 44.0,
                        minHeight: 44.0,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Container(
                        width: 36.0,
                        height: 36.0,
                        decoration: BoxDecoration(
                          color: palette.roseSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.x,
                          size: 16.0,
                          color: palette.roseInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),
                _GreenPreferenceSwitchRow(
                  title: l10n.haidReminderTitle,
                  subtitle: l10n.haidReminderSubtitle,
                  value: store.remindersEnabled,
                  onChanged: store.setRemindersEnabled,
                ),
                Divider(height: 1.0, color: palette.roseBorder),
                _GreenPreferenceSwitchRow(
                  title: l10n.haidQuranNoticeTitle,
                  subtitle: l10n.haidQuranNoticeSubtitle,
                  value: store.quranNoticeEnabled,
                  onChanged: store.setQuranNoticeEnabled,
                ),
                const SizedBox(height: QurafySpacing.space4),
                Container(
                  padding: const EdgeInsets.all(QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: palette.roseSoft,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(color: palette.roseBorder, width: 1.0),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Icon(
                          LucideIcons.lock,
                          size: 14.0,
                          color: palette.roseMuted,
                        ),
                      ),
                      const SizedBox(width: QurafySpacing.space3),
                      Expanded(
                        child: Text(
                          l10n.haidPrivacyNote,
                          style: typography.caption.copyWith(
                            color: palette.roseMuted,
                            fontSize: 12.0,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GreenPreferenceSwitchRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _GreenPreferenceSwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: typography.caption.copyWith(
                    color: palette.roseMuted,
                    fontSize: 12.0,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Switch(
            value: value,
            onChanged: onChanged,
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return colors.onAccent;
              return colors.muted;
            }),
            trackColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return colors.accent;
              return colors.edgeSoft;
            }),
            trackOutlineColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return Colors.transparent;
              }
              return colors.edge;
            }),
          ),
        ],
      ),
    );
  }
}

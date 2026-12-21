import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../state/ramadan_preview_mode.dart';
import '../state/ramadan_ui_controller.dart';
import '../widgets/ramadan_status_view.dart';

/// Layar Pengaturan Mode Ramadan 1448 H (`/ramadan/settings`).
///
/// Menyediakan toggle pratinjau Tema Ramadan, toggle pengingat ibadah lokal,
/// serta catatan bahwa seluruh state bersifat UI-only dalam tampilan datar.
class RamadanSettingsPage extends StatelessWidget {
  final RamadanUiController? controller;

  const RamadanSettingsPage({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    final resolvedController = controller ?? RamadanUiController.instance;
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = isDark ? colors.edge : colors.edgeSoft;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          l10n.ramadanSettingsTitle,
          style: typography.heading.copyWith(
            fontSize: 17.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: resolvedController,
        builder: (context, _) {
          if (resolvedController.status != RamadanViewStatus.ready) {
            return RamadanStatusView(
              status: resolvedController.status,
              onRetry: resolvedController.retry,
            );
          }

          final reminders = resolvedController.profile.reminders;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space3,
                QurafySpacing.space4,
                QurafySpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QfSectionLabel(l10n.ramadanSettingsPreviewSection),
                  const SizedBox(height: QurafySpacing.space2),
                  ValueListenableBuilder<bool>(
                    valueListenable: RamadanPreviewMode.instance,
                    builder: (context, isPreviewEnabled, _) => QfSurfaceCard(
                      border: Border.all(
                        color: isPreviewEnabled
                            ? ornament.goldBorder
                            : hairline,
                        width: 1.0,
                      ),
                      shadow: const [],
                      child: _RamadanSwitchRow(
                        switchKey: const ValueKey(
                          'ramadan_preview_theme_switch',
                        ),
                        leading: Container(
                          width: 36.0,
                          height: 36.0,
                          decoration: BoxDecoration(
                            color: colors.paper,
                            borderRadius: BorderRadius.circular(10.0),
                            border: Border.all(color: hairline, width: 1.0),
                          ),
                          alignment: Alignment.center,
                          child: const RamadanBrandMark(size: 14.0),
                        ),
                        title: l10n.ramadanSettingsPreviewTitle,
                        subtitle: l10n.ramadanSettingsPreviewSubtitle,
                        value: isPreviewEnabled,
                        onChanged: RamadanPreviewMode.instance.setEnabled,
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space6),
                  QfSectionLabel(l10n.ramadanSettingsRemindersSection),
                  const SizedBox(height: QurafySpacing.space2),
                  QfSurfaceCard(
                    border: Border.all(color: hairline, width: 1.0),
                    shadow: const [],
                    child: Column(
                      children: [
                        _RamadanSwitchRow(
                          switchKey: const ValueKey(
                            'ramadan_reminder_tilawah_switch',
                          ),
                          leading: _ReminderIconBadge(
                            icon: LucideIcons.bookOpen,
                          ),
                          title: l10n.ramadanSettingsReminderTilawah,
                          subtitle: l10n.ramadanSettingsReminderTilawahDesc,
                          value: reminders.tilawahEnabled,
                          onChanged: resolvedController.toggleTilawahReminder,
                        ),
                        Divider(height: 1.0, thickness: 1.0, color: hairline),
                        _RamadanSwitchRow(
                          switchKey: const ValueKey(
                            'ramadan_reminder_imsak_switch',
                          ),
                          leading: _ReminderIconBadge(
                            icon: LucideIcons.sunrise,
                          ),
                          title: l10n.ramadanSettingsReminderImsakIftar,
                          subtitle: l10n.ramadanSettingsReminderImsakIftarDesc,
                          value: reminders.imsakIftarEnabled,
                          onChanged:
                              resolvedController.toggleImsakIftarReminder,
                        ),
                        Divider(height: 1.0, thickness: 1.0, color: hairline),
                        _RamadanSwitchRow(
                          switchKey: const ValueKey(
                            'ramadan_reminder_tarawih_switch',
                          ),
                          leading: _ReminderIconBadge(
                            icon: LucideIcons.moonStar,
                          ),
                          title: l10n.ramadanSettingsReminderTarawih,
                          subtitle: l10n.ramadanSettingsReminderTarawihDesc,
                          value: reminders.tarawihEnabled,
                          onChanged: resolvedController.toggleTarawihReminder,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSurfaceCard(
                    padding: QurafySpacing.all4,
                    color: colors.surface,
                    border: Border.all(color: hairline, width: 1.0),
                    shadow: const [],
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(LucideIcons.info, size: 16.0, color: colors.muted),
                        const SizedBox(width: QurafySpacing.space3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.ramadanSettingsUiOnlyTitle,
                                style: typography.label.copyWith(
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w600,
                                  color: colors.ink,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                l10n.ramadanSettingsUiOnlyBody,
                                style: typography.caption.copyWith(
                                  fontSize: 12.0,
                                  color: colors.muted,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Baris toggle pengaturan Ramadan dengan tata letak aman untuk layar 320dp
/// dan skala teks 1.3.
class _RamadanSwitchRow extends StatelessWidget {
  final Key switchKey;
  final Widget leading;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _RamadanSwitchRow({
    required this.switchKey,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            leading,
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: typography.body.copyWith(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle,
                    style: typography.caption.copyWith(
                      fontSize: 12.0,
                      color: colors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Switch.adaptive(
              key: switchKey,
              value: value,
              activeTrackColor: colors.accent,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak ikon pengingat datar ber-hairline tenang.
class _ReminderIconBadge extends StatelessWidget {
  final IconData icon;

  const _ReminderIconBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 36.0,
      height: 36.0,
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(
          color: isDark ? colors.edge : colors.edgeSoft,
          width: 1.0,
        ),
      ),
      child: Icon(icon, size: 17.0, color: colors.muted),
    );
  }
}

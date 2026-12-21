import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

import '../widgets/reminder_section_card.dart';

/// Penjelasan tiap pengaturan di halaman pengaturan pemberitahuan.
///
/// Halaman ini murni teks: tanpa bloc, tanpa jaringan, tanpa sakelar. Ia hanya
/// menjawab "pengaturan ini artinya apa" dan tidak pernah mengubah preferensi.
class NotificationInfoPage extends StatelessWidget {
  static const String path = '/settings/notifications/info';

  const NotificationInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          l10n.notifInfoTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space1,
                  vertical: QurafySpacing.space2,
                ),
                child: Text(
                  l10n.notifInfoIntro,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 13.0,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              _section(
                context,
                title: l10n.notifSectionWisdomAchievements,
                entries: [
                  _InfoEntry(
                    title: l10n.notifHikmahTitle,
                    body: l10n.notifInfoHikmahBody,
                  ),
                  _InfoEntry(
                    title: l10n.notifAchievementsTitle,
                    body: l10n.notifInfoAchievementsBody,
                  ),
                ],
              ),
              _section(
                context,
                title: l10n.notifSectionKhatamReminders,
                entries: [
                  _InfoEntry(
                    title: l10n.reminderDailyTitle,
                    body: l10n.notifInfoDailyBody,
                  ),
                  _InfoEntry(
                    title: l10n.reminderSendHourTitle,
                    body: l10n.notifInfoSendHourBody,
                  ),
                  _InfoEntry(
                    title: l10n.reminderWeekendTitle,
                    body: l10n.notifInfoWeekendBody,
                  ),
                  _InfoEntry(
                    title: l10n.reminderBehindTitle,
                    body: l10n.notifInfoBehindBody,
                  ),
                  _InfoEntry(
                    title: l10n.reminderBehindSendHourTitle,
                    body: l10n.notifInfoBehindHourBody,
                  ),
                ],
              ),
              _section(
                context,
                title: l10n.notifSectionGroupKhatam,
                entries: [
                  _InfoEntry(
                    title: l10n.notifGroupTitle,
                    body: l10n.notifInfoGroupBody,
                  ),
                ],
              ),
              ReminderSectionCard(
                dividerIndent: QfSettingsTile.horizontalPadding,
                children: [
                  _InfoEntry(
                    title: l10n.notifSectionQuietHours,
                    body: l10n.notifInfoQuietHoursBody,
                  ),
                  _InfoEntry(
                    title: l10n.reminderQuietHoursStart,
                    body: l10n.notifInfoQuietHoursStartBody,
                  ),
                  _InfoEntry(
                    title: l10n.reminderQuietHoursEnd,
                    body: l10n.notifInfoQuietHoursEndBody,
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space6),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required String title,
    required List<Widget> entries,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReminderSectionHeader(title: title),
        ReminderSectionCard(
          dividerIndent: QfSettingsTile.horizontalPadding,
          children: entries,
        ),
        const SizedBox(height: QurafySpacing.space5),
      ],
    );
  }
}

/// Satu pengaturan: namanya sama dengan baris di halaman pengaturan, lalu
/// penjelasan singkat di bawahnya.
class _InfoEntry extends StatelessWidget {
  final String title;
  final String body;

  const _InfoEntry({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QfSettingsTile.horizontalPadding,
        vertical: QurafySpacing.space3 + 3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: typography.body.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

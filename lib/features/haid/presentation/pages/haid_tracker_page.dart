import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../../domain/haid_preview_store.dart';

const List<String> _monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _formatDayMonth(DateTime date) =>
    '${date.day} ${_monthShort[date.month - 1]}';

/// Halaman tracker haid — tampilan saja, datanya dummy dari [HaidPreviewStore].
///
/// Isi: status hari ini dengan satu tombol tandai mulai/selesai, perkiraan
/// siklus berikutnya, riwayat, dan dua pengaturan. Belum ada penyimpanan,
/// pengingat, maupun hubungan ke rencana khatam.
class HaidTrackerPage extends StatelessWidget {
  const HaidTrackerPage({super.key});

  static const String path = '/settings/haid';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final store = HaidPreviewStore.instance;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          l10n.haidTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final predicted = store.predictedNextStart;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space2,
              QurafySpacing.space4,
              QurafySpacing.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusCard(store: store),
                const SizedBox(height: QurafySpacing.space4 + 4),

                QfSectionLabel(l10n.haidSectionCycle),
                const SizedBox(height: QurafySpacing.space1),
                QfSurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                    vertical: QurafySpacing.space3,
                  ),
                  child: Column(
                    children: [
                      _InfoRow(
                        label: l10n.haidNextPrediction,
                        value: predicted == null
                            ? l10n.haidPredictionUnknown
                            : l10n.haidPredictionAround(
                                _formatDayMonth(predicted),
                              ),
                      ),
                      Divider(
                        color: colors.edgeSoft,
                        height: QurafySpacing.space5,
                        thickness: 1,
                      ),
                      _InfoRow(
                        label: l10n.haidAverageCycle,
                        value: l10n.haidDaysCount(store.averageCycleDays),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4 + 4),

                QfSectionLabel(l10n.haidSectionHistory),
                const SizedBox(height: QurafySpacing.space1),
                _HistoryCard(cycles: store.history),
                const SizedBox(height: QurafySpacing.space4 + 4),

                QfSectionLabel(l10n.haidSectionSettings),
                const SizedBox(height: QurafySpacing.space1),
                QfSurfaceCard(
                  child: Column(
                    children: [
                      _SwitchRow(
                        title: l10n.haidReminderTitle,
                        subtitle: l10n.haidReminderSubtitle,
                        value: store.remindersEnabled,
                        onChanged: store.setRemindersEnabled,
                      ),
                      Divider(color: colors.edgeSoft, height: 1, thickness: 1),
                      _SwitchRow(
                        title: l10n.haidQuranNoticeTitle,
                        subtitle: l10n.haidQuranNoticeSubtitle,
                        value: store.quranNoticeEnabled,
                        onChanged: store.setQuranNoticeEnabled,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.lock, size: 14, color: colors.faint),
                    const SizedBox(width: QurafySpacing.space2),
                    Expanded(
                      child: Text(
                        l10n.haidPrivacyNote,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Kartu paling atas: keadaan hari ini dan satu tombol besar.
class _StatusCard extends StatelessWidget {
  final HaidPreviewStore store;

  const _StatusCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: store.isActive ? colors.accent : colors.edge,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                store.isActive
                    ? l10n.haidStatusActive
                    : l10n.haidStatusInactive,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            store.isActive
                ? l10n.haidStatusActiveBody(store.activeDay)
                : l10n.haidStatusInactiveBody,
            style: typography.body.copyWith(color: colors.muted, height: 1.45),
          ),
          const SizedBox(height: QurafySpacing.space4),
          QfButton(
            label: store.isActive ? l10n.haidActionEnd : l10n.haidActionStart,
            variant: store.isActive
                ? QfButtonVariant.secondary
                : QfButtonVariant.primary,
            size: QfButtonSize.md,
            expand: true,
            onPressed: store.isActive ? store.endToday : store.startToday,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: typography.body.copyWith(color: colors.body, fontSize: 14),
          ),
        ),
        Text(
          value,
          style: typography.body.copyWith(
            color: colors.ink,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final List<HaidCycle> cycles;

  const _HistoryCard({required this.cycles});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      child: Column(
        children: [
          for (var i = cycles.length - 1; i >= 0; i--) ...[
            if (i != cycles.length - 1)
              Divider(color: colors.edgeSoft, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: QurafySpacing.space3,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.haidHistoryRange(
                        _formatDayMonth(cycles[i].start),
                        _formatDayMonth(cycles[i].end),
                      ),
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    l10n.haidDaysCount(cycles[i].days),
                    style: typography.caption.copyWith(color: colors.muted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space2,
        QurafySpacing.space3,
      ),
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
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: typography.caption.copyWith(color: colors.muted),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

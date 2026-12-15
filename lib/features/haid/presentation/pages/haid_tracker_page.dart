import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';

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
/// Sengaja tanpa kartu: seluruh halaman berdiri di atas `paper` dengan garis
/// rambut sebagai pemisah, satu angka besar sebagai fokus, dan satu elemen
/// visual (trek siklus). Kartu bertumpuk membuat tiga bagian kecil terlihat
/// seperti dasbor, padahal isinya cuma satu status dan dua daftar.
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
            fontWeight: FontWeight.w600,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space5,
              QurafySpacing.space3,
              QurafySpacing.space5,
              QurafySpacing.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusHeader(store: store),
                const SizedBox(height: QurafySpacing.space5),
                QfButton(
                  label: store.isActive
                      ? l10n.haidActionEnd
                      : l10n.haidActionStart,
                  variant: store.isActive
                      ? QfButtonVariant.secondary
                      : QfButtonVariant.primary,
                  size: QfButtonSize.lg,
                  expand: true,
                  onPressed: store.isActive ? store.endToday : store.startToday,
                ),
                const SizedBox(height: QurafySpacing.space8),

                _CycleSection(store: store),
                const SizedBox(height: QurafySpacing.space8),

                _Hairline(color: colors.edgeSoft),
                const SizedBox(height: QurafySpacing.space5),
                _SectionLabel(text: l10n.haidSectionHistory),
                const SizedBox(height: QurafySpacing.space2),
                for (final cycle in store.history.reversed)
                  _HistoryRow(cycle: cycle),
                const SizedBox(height: QurafySpacing.space5),

                _Hairline(color: colors.edgeSoft),
                const SizedBox(height: QurafySpacing.space5),
                _SectionLabel(text: l10n.haidSectionSettings),
                const SizedBox(height: QurafySpacing.space1),
                _SwitchRow(
                  title: l10n.haidReminderTitle,
                  subtitle: l10n.haidReminderSubtitle,
                  value: store.remindersEnabled,
                  onChanged: store.setRemindersEnabled,
                ),
                _SwitchRow(
                  title: l10n.haidQuranNoticeTitle,
                  subtitle: l10n.haidQuranNoticeSubtitle,
                  value: store.quranNoticeEnabled,
                  onChanged: store.setQuranNoticeEnabled,
                ),
                const SizedBox(height: QurafySpacing.space6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.lock, size: 13, color: colors.faint),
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

class _StatusHeader extends StatelessWidget {
  final HaidPreviewStore store;

  const _StatusHeader({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final predicted = store.predictedNextStart;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          store.isActive ? l10n.haidStatusActive : l10n.haidStatusInactive,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 28,
            fontWeight: FontWeight.w600,
            height: 1.15,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          store.isActive
              ? l10n.haidStatusActiveBody(store.activeDay)
              : predicted == null
              ? l10n.haidStatusInactiveBody
              : l10n.haidStatusInactivePredicted(_formatDayMonth(predicted)),
          style: typography.body.copyWith(color: colors.muted, height: 1.45),
        ),
      ],
    );
  }
}

/// Trek siklus: seberapa jauh hari ini dari awal siklus terakhir, dan kapan
/// perkiraan berikutnya. Satu-satunya elemen visual di halaman ini.
class _CycleSection extends StatelessWidget {
  final HaidPreviewStore store;

  const _CycleSection({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    final cycleDays = store.averageCycleDays;
    final DateTime start;
    final int elapsed;
    if (store.isActive) {
      start = store.activeStart!;
      elapsed = store.activeDay;
    } else {
      final history = store.history;
      start = history.isEmpty ? DateTime.now() : history.last.start;
      elapsed = DateTime.now().difference(start).inDays + 1;
    }
    final fraction = (elapsed / cycleDays).clamp(0.0, 1.0);
    final next = store.predictedNextStart;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              store.isActive
                  ? l10n.haidCycleDayActive(elapsed)
                  : l10n.haidCycleDay(elapsed, cycleDays),
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              l10n.haidAverageCycle,
              style: typography.caption.copyWith(color: colors.muted),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        ClipRRect(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 3,
            backgroundColor: colors.edgeSoft,
            valueColor: AlwaysStoppedAnimation<Color>(colors.ink),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Row(
          children: [
            Text(
              _formatDayMonth(start),
              style: typography.caption.copyWith(color: colors.muted),
            ),
            const Spacer(),
            Text(
              next == null ? '—' : _formatDayMonth(next),
              style: typography.caption.copyWith(color: colors.muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      text,
      style: typography.caption.copyWith(
        color: colors.muted,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  final Color color;

  const _Hairline({required this.color});

  @override
  Widget build(BuildContext context) => Container(height: 1, color: color);
}

class _HistoryRow extends StatelessWidget {
  final HaidCycle cycle;

  const _HistoryRow({required this.cycle});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.haidHistoryRange(
                _formatDayMonth(cycle.start),
                _formatDayMonth(cycle.end),
              ),
              style: typography.body.copyWith(color: colors.ink, fontSize: 15),
            ),
          ),
          Text(
            l10n.haidDaysCount(cycle.days),
            style: typography.caption.copyWith(color: colors.muted),
          ),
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
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space2),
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
                    fontSize: 15,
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

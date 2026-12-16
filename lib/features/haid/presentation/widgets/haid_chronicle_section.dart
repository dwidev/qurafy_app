import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/qf_native_confirm_dialog.dart';
import 'package:qurafy_app/core/widgets/qf_snack_bar.dart';

import '../../domain/entities/haid_period.dart';
import '../../domain/haid_cycle_calendar.dart';
import '../bloc/haid_cubit.dart';
import '../bloc/haid_state.dart';
import 'haid_date_formatter.dart';
import 'haid_palette.dart';

/// Bagian "Catatan siklus" dengan kartu riwayat bersih khas Qurafy dan aksen
/// merah selektif pada penanda haid: emblem tetes merah lembut, pil durasi,
/// dan batang durasi proporsional di atas track netral.
class HaidChronicleSection extends StatelessWidget {
  final HaidState state;
  final HaidCubit cubit;

  const HaidChronicleSection({
    super.key,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final history = state.history;
    final intervals = HaidCycleCalendar.cycleIntervals(history);
    final scaleDays = state.historyScaleDays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.haidChronicleHeading,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 16.0,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (history.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                ),
                child: Text(
                  l10n.haidChronicleCount(history.length),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3),
        if (history.isEmpty)
          QfSurfaceCard(
            radius: 20.0,
            shadow: const [],
            padding: const EdgeInsets.all(QurafySpacing.space5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38.0,
                  height: 38.0,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Icon(
                    LucideIcons.calendar,
                    size: 17.0,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.haidChronicleEmpty,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space1),
                      Text(
                        l10n.haidChronicleEmptyHint,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 13.0,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          for (var i = history.length - 1; i >= 0; i--)
            Padding(
              padding: EdgeInsets.only(
                top: i == history.length - 1 ? 0.0 : QurafySpacing.space3,
              ),
              child: _ChronicleCard(
                cycle: history[i],
                intervalDays: intervals[i],
                scaleDays: scaleDays,
                onEdit: () => _editCycle(context, history[i]),
                onDelete: () => _deleteCycle(context, history[i]),
              ),
            ),
      ],
    );
  }

  Future<void> _editCycle(BuildContext context, HaidPeriod cycle) async {
    final l10n = context.l10n;
    final range = await showDialog<(DateTime, DateTime)>(
      context: context,
      builder: (_) => _HaidCycleDialog(cycle: cycle),
    );
    if (range == null || !context.mounted) return;
    final saved = await cubit.updateCycle(
      cycle,
      start: range.$1,
      end: range.$2,
    );
    if (!saved && context.mounted) {
      QfSnackBar.error(context, l10n.haidSaveFailed);
    }
  }

  Future<void> _deleteCycle(BuildContext context, HaidPeriod cycle) async {
    final l10n = context.l10n;
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: l10n.haidDeleteTitle,
      message: l10n.haidDeleteMessage,
      confirmLabel: l10n.haidDeleteAction,
      cancelLabel: l10n.commonCancel,
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await cubit.deleteCycle(cycle);
    if (!deleted && context.mounted) {
      QfSnackBar.error(context, l10n.haidDeleteFailed);
    }
  }
}

/// Dialog ubah rentang satu siklus. Tanggal akhir tidak boleh mendahului
/// tanggal mulai; simpan dinonaktifkan sampai rentang valid.
class _HaidCycleDialog extends StatefulWidget {
  final HaidPeriod cycle;

  const _HaidCycleDialog({required this.cycle});

  @override
  State<_HaidCycleDialog> createState() => _HaidCycleDialogState();
}

class _HaidCycleDialogState extends State<_HaidCycleDialog> {
  late DateTime _start = widget.cycle.startedOn;
  late DateTime _end = widget.cycle.endedOn ?? widget.cycle.startedOn;

  Future<void> _pick({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      locale: Localizations.localeOf(context),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final valid = !_end.isBefore(_start);

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
        side: BorderSide(color: colors.edgeSoft),
      ),
      title: Text(
        l10n.haidEditTitle,
        style: typography.body.copyWith(
          fontSize: 18.0,
          fontWeight: FontWeight.w600,
          color: colors.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DateRow(
            label: l10n.haidEditStart,
            date: _start,
            onTap: () => _pick(isStart: true),
          ),
          const SizedBox(height: QurafySpacing.space2),
          _DateRow(
            label: l10n.haidEditEnd,
            date: _end,
            onTap: () => _pick(isStart: false),
          ),
          if (!valid) ...[
            const SizedBox(height: QurafySpacing.space2),
            Text(
              l10n.haidEditInvalidRange,
              style: typography.caption.copyWith(
                fontSize: 13.0,
                color: colors.danger,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: valid
              ? () => Navigator.of(context).pop((_start, _end))
              : null,
          child: Text(l10n.coreSaveLabel),
        ),
      ],
    );
  }
}

/// Satu baris tanggal yang bisa diketuk di dalam dialog ubah siklus.
class _DateRow extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _DateRow({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.0),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space3,
          vertical: QurafySpacing.space3,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: colors.edgeSoft),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: typography.caption.copyWith(
                  fontSize: 13.0,
                  color: colors.muted,
                ),
              ),
            ),
            Text(
              HaidDateFormatter.dayMonth(context, date),
              style: typography.body.copyWith(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu riwayat tunggal satu siklus haid di atas permukaan netral Qurafy
/// dengan aksen merah selektif pada ikon tetes, pil durasi, dan batang durasi.
class _ChronicleCard extends StatelessWidget {
  final HaidPeriod cycle;
  final int? intervalDays;
  final int scaleDays;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ChronicleCard({
    required this.cycle,
    required this.intervalDays,
    required this.scaleDays,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final barFraction = (cycle.days / scaleDays).clamp(0.12, 1.0);

    return QfSurfaceCard(
      radius: 18.0,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38.0,
                height: 38.0,
                decoration: BoxDecoration(
                  color: palette.periodSoft,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Icon(
                  LucideIcons.droplet,
                  size: 16.0,
                  color: palette.periodAccent,
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.haidHistoryRange(
                        HaidDateFormatter.dayMonth(context, cycle.startedOn),
                        HaidDateFormatter.dayMonth(
                          context,
                          cycle.endedOn ?? cycle.startedOn,
                        ),
                      ),
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 15.0,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (intervalDays != null) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        l10n.haidChronicleInterval(intervalDays!),
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11.0,
                  vertical: 5.0,
                ),
                decoration: BoxDecoration(
                  color: palette.periodSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  border: Border.all(
                    color: palette.periodSoftBorder,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  l10n.haidDaysCount(cycle.days),
                  style: typography.label.copyWith(
                    color: palette.periodInk,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          ClipRRect(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            child: SizedBox(
              height: 5.0,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: colors.edgeSoft),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: barFraction,
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.periodFill,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusPill,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _CardAction(
                icon: LucideIcons.pencil,
                label: l10n.haidEditAction,
                onTap: onEdit,
              ),
              const SizedBox(width: QurafySpacing.space1),
              _CardAction(
                icon: LucideIcons.trash2,
                label: l10n.haidDeleteAction,
                onTap: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Aksi teks kecil di kaki kartu riwayat siklus.
class _CardAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CardAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14.0, color: colors.muted),
            const SizedBox(width: 4.0),
            Text(
              label,
              style: typography.caption.copyWith(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: colors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

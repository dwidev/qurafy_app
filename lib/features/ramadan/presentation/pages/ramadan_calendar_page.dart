import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/ramadan_day_record.dart';
import '../state/ramadan_ui_controller.dart';
import '../widgets/ramadan_check_in_tile.dart';
import '../widgets/ramadan_ornaments.dart';
import '../widgets/ramadan_status_view.dart';

/// Layar Kalender Ramadan 30 hari (`/ramadan/calendar`).
///
/// Menampilkan ringkasan streak, grid hari 1–30 dengan tanda ketupat selesai
/// dan sorotan hari berjalan, serta riwayat check-in untuk hari yang dipilih.
class RamadanCalendarPage extends StatefulWidget {
  final RamadanUiController? controller;

  const RamadanCalendarPage({super.key, this.controller});

  @override
  State<RamadanCalendarPage> createState() => _RamadanCalendarPageState();
}

class _RamadanCalendarPageState extends State<RamadanCalendarPage> {
  late int _selectedDay;

  RamadanUiController get _controller =>
      widget.controller ?? RamadanUiController.instance;

  @override
  void initState() {
    super.initState();
    _selectedDay = _controller.profile.currentDay;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cellHeight = (58.0 * textScale.clamp(1.0, 1.5)).roundToDouble();

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          l10n.ramadanCalendarTitle,
          style: typography.heading.copyWith(
            fontSize: 17.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.status != RamadanViewStatus.ready) {
            return RamadanStatusView(
              status: _controller.status,
              onRetry: _controller.retry,
            );
          }

          final profile = _controller.profile;
          final selectedRecord = profile.dayRecord(_selectedDay);
          final isFuture = _selectedDay > profile.currentDay;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space2,
                QurafySpacing.space4,
                QurafySpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QfSurfaceCard(
                    padding: QurafySpacing.all4,
                    border: Border.all(color: ornament.goldBorder, width: 1.0),
                    child: Row(
                      children: [
                        Container(
                          width: 42.0,
                          height: 42.0,
                          decoration: BoxDecoration(
                            color: ornament.goldSoft,
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                          alignment: Alignment.center,
                          child: const KetupatMark(size: 26.0),
                        ),
                        const SizedBox(width: QurafySpacing.space3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.ramadanStreakDays(profile.streakDays),
                                style: typography.heading.copyWith(
                                  fontSize: 17.0,
                                  fontWeight: FontWeight.w600,
                                  color: colors.ink,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                l10n.ramadanCalendarCompletedDays(
                                  profile.completedDaysCount,
                                  profile.totalDays,
                                ),
                                style: typography.caption.copyWith(
                                  fontSize: 12.0,
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  QfSurfaceCard(
                    padding: QurafySpacing.all3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: profile.days.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 5,
                                crossAxisSpacing: 6.0,
                                mainAxisSpacing: 6.0,
                                mainAxisExtent: cellHeight,
                              ),
                          itemBuilder: (context, index) {
                            final record = profile.days[index];
                            final isToday = record.day == profile.currentDay;
                            final isSelected = record.day == _selectedDay;
                            final upcoming = record.day > profile.currentDay;

                            return _CalendarDayCell(
                              record: record,
                              isToday: isToday,
                              isSelected: isSelected,
                              isUpcoming: upcoming,
                              onTap: () =>
                                  setState(() => _selectedDay = record.day),
                            );
                          },
                        ),
                        const SizedBox(height: QurafySpacing.space3),
                        Wrap(
                          spacing: QurafySpacing.space4,
                          runSpacing: QurafySpacing.space2,
                          children: [
                            _CalendarLegendItem(
                              leading: const KetupatMark(size: 14.0),
                              label: l10n.ramadanCalendarLegendDone,
                            ),
                            _CalendarLegendItem(
                              leading: Container(
                                width: 12.0,
                                height: 12.0,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: ornament.gold,
                                    width: 2.0,
                                  ),
                                ),
                              ),
                              label: l10n.ramadanCalendarLegendToday,
                            ),
                            _CalendarLegendItem(
                              leading: Container(
                                width: 12.0,
                                height: 12.0,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colors.edgeSoft,
                                ),
                              ),
                              label: l10n.ramadanCalendarLegendUpcoming,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfSectionLabel(
                    l10n.ramadanCalendarDayDetailTitle(_selectedDay),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  if (isFuture)
                    QfSurfaceCard(
                      padding: QurafySpacing.all4,
                      child: Row(
                        children: [
                          const RamadanCompactMotif(size: 32.0),
                          const SizedBox(width: QurafySpacing.space3),
                          Expanded(
                            child: Text(
                              l10n.ramadanCalendarDayUpcomingNote,
                              style: typography.body.copyWith(
                                fontSize: 13.0,
                                color: colors.muted,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    QfSurfaceCard(
                      padding: QurafySpacing.all4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.ramadanCalendarDayPagesRead(
                              selectedRecord.pagesRead,
                              selectedRecord.targetPages,
                            ),
                            style: typography.label.copyWith(
                              fontSize: 13.0,
                              color: colors.muted,
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space3),
                          RamadanCheckInTile(
                            title: l10n.ramadanCheckTilawah,
                            icon: LucideIcons.bookOpenCheck,
                            checked: selectedRecord.tilawahDone,
                            onTap: () => _controller.toggleDayCheckIn(
                              selectedRecord.day,
                              RamadanCheckInType.tilawah,
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space2),
                          RamadanCheckInTile(
                            title: l10n.ramadanCheckPuasa,
                            icon: LucideIcons.sunMedium,
                            checked: selectedRecord.puasaDone,
                            onTap: () => _controller.toggleDayCheckIn(
                              selectedRecord.day,
                              RamadanCheckInType.puasa,
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space2),
                          RamadanCheckInTile(
                            title: l10n.ramadanCheckTarawih,
                            icon: LucideIcons.moonStar,
                            checked: selectedRecord.tarawihDone,
                            onTap: () => _controller.toggleDayCheckIn(
                              selectedRecord.day,
                              RamadanCheckInType.tarawih,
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

/// Satu sel hari (1–30) pada grid kalender Ramadan dengan ketupat penanda
/// selesai dan cincin sorotan untuk hari berjalan maupun pilihan pengguna.
class _CalendarDayCell extends StatelessWidget {
  final RamadanDayRecord record;
  final bool isToday;
  final bool isSelected;
  final bool isUpcoming;
  final VoidCallback onTap;

  const _CalendarDayCell({
    required this.record,
    required this.isToday,
    required this.isSelected,
    required this.isUpcoming,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final ornament = RamadanOrnamentPalette.of(context);

    final bgColor = record.isCompleted
        ? colors.accentSoft
        : isToday
        ? ornament.goldSoft
        : isUpcoming
        ? colors.paper
        : colors.edgeSoft;

    final borderColor = isSelected
        ? colors.ink
        : isToday
        ? ornament.gold
        : record.isCompleted
        ? colors.accent.withValues(alpha: 0.35)
        : colors.edgeSoft;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('ramadan_calendar_day_${record.day}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: borderColor,
              width: isSelected || isToday ? 1.5 : 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${record.day}',
                maxLines: 1,
                style: typography.caption.copyWith(
                  fontSize: 12.0,
                  fontWeight: isToday || isSelected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: isUpcoming ? colors.faint : colors.ink,
                ),
              ),
              const SizedBox(height: 3.0),
              if (record.isCompleted)
                const KetupatMark(size: 16.0)
              else if (isToday)
                Icon(LucideIcons.sparkles, size: 13.0, color: ornament.gold)
              else
                Container(
                  width: 5.0,
                  height: 5.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isUpcoming
                        ? colors.edge
                        : colors.muted.withValues(alpha: 0.45),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu item legenda penanda warna di bawah grid kalender 30 hari.
class _CalendarLegendItem extends StatelessWidget {
  final Widget leading;
  final String label;

  const _CalendarLegendItem({required this.leading, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leading,
        const SizedBox(width: 6.0),
        Text(
          label,
          style: typography.caption.copyWith(
            fontSize: 12.0,
            color: colors.muted,
          ),
        ),
      ],
    );
  }
}

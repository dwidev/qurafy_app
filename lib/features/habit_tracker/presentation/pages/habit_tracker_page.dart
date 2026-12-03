import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/failure_copy.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/habit.dart';
import '../bloc/habit_tracker_bloc.dart';
import '../bloc/habit_tracker_event.dart';
import '../bloc/habit_tracker_state.dart';
import '../widgets/animated_habit_list.dart';
import '../widgets/habit_empty_state.dart';
import '../widgets/habit_progress_header.dart';
import '../widgets/habit_tracker_skeleton.dart';
import '../widgets/prayer_checklist.dart';
import 'habit_form_page.dart';

/// Habit Tracker: layar untuk melihat kebiasaan harian (sholat, ibadah, dan
/// kebiasaan pribadi) yang dimuat dari `GET /api/v1/habits`.
///
/// Tampilan bersifat **baca saja**: endpoint tulis (§12.2–§12.7 pada
/// `docs/api-contract.md`) belum tersedia, jadi centang tidak boleh menyimpan
/// state tanpa konfirmasi server (`AGENTS.md` §4.5).
class HabitTrackerPage extends StatelessWidget {
  const HabitTrackerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HabitTrackerBloc>(
      create: (_) => getIt<HabitTrackerBloc>()..add(const LoadHabitsEvent()),
      child: const _HabitTrackerView(),
    );
  }
}

class _HabitTrackerView extends StatelessWidget {
  const _HabitTrackerView();

  DateTime get _today => DateTime.now();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Notifikasi pengingat habit membuka layar ini dengan `go`, sehingga tak
      // ada tumpukan untuk di-pop. Tombol/system back jatuh ke dashboard.
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRouter.dashboardPath);
      },
      child: Scaffold(
        backgroundColor: context.colors.paper,
        appBar: _buildAppBar(context),
        body: SafeArea(
          child: BlocConsumer<HabitTrackerBloc, HabitTrackerState>(
            listener: (context, state) {
              if (state is HabitTrackerLoaded && state.errorMessage != null) {
                QfSnackBar.error(
                  context,
                  localizedFailureMessage(
                    context,
                    code: state.errorCode,
                    message: state.errorMessage,
                  ),
                );
                context.read<HabitTrackerBloc>().add(
                  const ClearHabitErrorEvent(),
                );
              }
            },
            builder: (context, state) {
              if (state is HabitTrackerLoading ||
                  state is HabitTrackerInitial) {
                return const HabitTrackerSkeleton();
              }
              if (state is HabitTrackerFailure) {
                return _FailureBody(
                  message: localizedFailureMessage(
                    context,
                    code: state.code,
                    message: state.message,
                  ),
                  onRetry: () => context.read<HabitTrackerBloc>().add(
                    const LoadHabitsEvent(),
                  ),
                );
              }

              final loaded = state as HabitTrackerLoaded;
              final prayers = loaded.data.prayers.items;
              final habits = loaded.data.habits;
              final todayHabits = habits
                  .where((h) => !h.isUpcomingOn(_today))
                  .toList();
              return RefreshIndicator(
                onRefresh: () async => context.read<HabitTrackerBloc>().add(
                  const LoadHabitsEvent(),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    QurafySpacing.space5,
                    QurafySpacing.space2,
                    QurafySpacing.space5,
                    QurafySpacing.space8,
                  ),
                  children: [
                    // 1. Fokal point tunggal: Kartu gelap QfPlanSurface
                    if (prayers.isNotEmpty || todayHabits.isNotEmpty) ...[
                      HabitProgressHeader(
                        habits: [...prayers, ...todayHabits],
                        date: _today,
                      ),
                      const SizedBox(height: QurafySpacing.space6),
                    ],

                    // 2. Section Sholat Fardhu
                    PrayerChecklist(
                      prayers: prayers,
                      date: _today,
                      onToggle: (prayer) =>
                          context.read<HabitTrackerBloc>().add(
                            TogglePrayerEvent(
                              prayerKey: prayer.id,
                              date: _today,
                              done: !prayer.isDoneOn(_today),
                            ),
                          ),
                    ),
                    const SizedBox(height: QurafySpacing.space6),

                    // 3. Section Kebiasaan Harian
                    if (habits.isEmpty)
                      HabitEmptyState(onAdd: () => _openCreate(context))
                    else ...[
                      _SectionHeader(
                        done: todayHabits
                            .where((h) => h.isDoneOn(_today))
                            .length,
                        total: todayHabits.length,
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      QfSurfaceCard(
                        radius: 18.0,
                        padding: EdgeInsets.zero,
                        child: AnimatedHabitList(
                          habits: habits,
                          date: _today,
                          onToggle: (habit) => _setEntry(
                            context,
                            habit,
                            habit.isDoneOn(_today) ? 0 : 1,
                          ),
                          onIncrement: (habit) => _setEntry(
                            context,
                            habit,
                            habit.progressOn(_today) + 1,
                          ),
                          onDecrement: (habit) => _setEntry(
                            context,
                            habit,
                            habit.progressOn(_today) > 0
                                ? habit.progressOn(_today) - 1
                                : 0,
                          ),
                          onPin: (habit) => _togglePin(context, habit),
                          onDelete: (habit) => _confirmDelete(context, habit),
                          onEdit: (habit) => _openEdit(context, habit),
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      _AddHabitButton(onTap: () => _openCreate(context)),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return AppBar(
      backgroundColor: colors.paper,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.habitTrackerTitle,
            style: typo.heading.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.ink,
              fontSize: 18.0,
              letterSpacing: -0.2,
            ),
          ),
          Text(
            context.l10n.habitTrackerSubtitle,
            style: typo.caption.copyWith(color: colors.muted, fontSize: 12.0),
          ),
        ],
      ),
      leading: IconButton(
        icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
        onPressed: () => context.canPop()
            ? context.pop()
            : context.go(AppRouter.dashboardPath),
      ),
      actions: [
        IconButton(
          tooltip: context.l10n.habitAddTooltip,
          icon: Icon(LucideIcons.plus, color: colors.ink, size: 20.0),
          onPressed: () => _openCreate(context),
        ),
        const SizedBox(width: 4.0),
      ],
    );
  }

  void _togglePin(BuildContext context, Habit habit) {
    context.read<HabitTrackerBloc>().add(
      SetHabitPinEvent(habitId: habit.id, isPinned: !habit.isPinned),
    );
  }

  Future<void> _openEdit(BuildContext context, Habit habit) async {
    final updated = await Navigator.of(context).push<Habit>(
      MaterialPageRoute(builder: (_) => HabitFormPage(initial: habit)),
    );
    if (updated == null || !context.mounted) return;

    context.read<HabitTrackerBloc>().add(UpdateHabitEvent(updated));
  }

  Future<void> _confirmDelete(BuildContext context, Habit habit) async {
    final l10n = context.l10n;
    final streak = habit.streak ?? habit.streakAsOf(_today);
    final message = streak >= 1
        ? l10n.habitDeleteBodyStreak(habit.title, streak)
        : l10n.habitDeleteBody(habit.title);

    final platform = Theme.of(context).platform;
    final isApple =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

    final bool? confirmed;
    if (isApple) {
      // iOS: action sheet native di bawah, bukan dialog tengah.
      confirmed = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (sheetContext) => CupertinoActionSheet(
          title: Text(l10n.habitDeleteTitle),
          message: Text(message),
          actions: [
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: Text(l10n.habitDeleteAction),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
        ),
      );
    } else {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.habitDeleteTitle),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.habitDeleteAction),
            ),
          ],
        ),
      );
    }

    if (confirmed == true && context.mounted) {
      context.read<HabitTrackerBloc>().add(DeleteHabitEvent(habit.id));
    }
  }

  void _setEntry(BuildContext context, Habit habit, int value) {
    context.read<HabitTrackerBloc>().add(
      SetHabitEntryEvent(habitId: habit.id, date: _today, value: value),
    );
  }

  Future<void> _openCreate(BuildContext context) async {
    final habit = await Navigator.of(context)
        .push<Habit>(MaterialPageRoute(builder: (_) => const HabitFormPage()));
    if (habit == null || !context.mounted) return;

    context.read<HabitTrackerBloc>().add(CreateHabitEvent(habit));
  }
}

/// Header section "Amalan & kebiasaan" beserta hitungan selesai hari ini.
class _SectionHeader extends StatelessWidget {
  final int done;
  final int total;

  const _SectionHeader({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          context.l10n.habitSectionTitle,
          style: typo.heading.copyWith(
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
            color: colors.ink,
            letterSpacing: -0.1,
          ),
        ),
        Text(
          context.l10n.habitDoneOfTotal(done, total),
          style: typo.caption.copyWith(
            fontSize: 12.0,
            fontWeight: FontWeight.w400,
            color: colors.faint,
          ),
        ),
      ],
    );
  }
}

class _AddHabitButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddHabitButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return QfSurfaceCard(
      radius: 18.0,
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.plus, color: colors.body, size: 15.0),
          const SizedBox(width: 6.0),
          Text(
            context.l10n.habitAdd,
            style: typo.body.copyWith(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: colors.body,
            ),
          ),
        ],
      ),
    );
  }
}

class _FailureBody extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _FailureBody({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: typo.body.copyWith(fontSize: 13.0, color: colors.body),
            ),
            const SizedBox(height: QurafySpacing.space3),
            TextButton(
              onPressed: onRetry,
              child: Text(context.l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}

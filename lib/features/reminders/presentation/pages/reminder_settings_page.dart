import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/services/notification_permission_service.dart';

import '../../domain/entities/reminder_kind.dart';
import '../bloc/reminder_settings_bloc.dart';
import '../bloc/reminder_settings_event.dart';
import '../bloc/reminder_settings_state.dart';
import '../widgets/daily_reminder_switch_card.dart';
import '../widgets/quiet_hours_section.dart';
import '../widgets/remind_during_pause_tile.dart';
import '../widgets/reminder_kind_tile.dart';
import '../widgets/reminder_section_card.dart';
import '../widgets/reminder_shift_notice.dart';
import '../widgets/send_hour_conflict_sheet.dart';
import '../widgets/send_hour_tile.dart';

class ReminderSettingsPage extends StatelessWidget {
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<ReminderSettingsBloc>()..add(const RemindersLoadRequested()),
      child: const _ReminderSettingsView(),
    );
  }
}

class _ReminderSettingsView extends StatelessWidget {
  const _ReminderSettingsView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
          'Pemberitahuan & Pengingat',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocListener<ReminderSettingsBloc, ReminderSettingsState>(
        listenWhen: (previous, current) {
          if (current is! ReminderSettingsLoaded) return false;
          if (previous is! ReminderSettingsLoaded) {
            return current.actionError != null ||
                current.sendHourSuggestion != null;
          }
          return current.actionError != previous.actionError ||
              current.sendHourSuggestion != previous.sendHourSuggestion;
        },
        listener: _onStateChanged,
        child: BlocBuilder<ReminderSettingsBloc, ReminderSettingsState>(
          builder: (context, state) {
            if (state is ReminderSettingsLoaded) {
              return _LoadedView(state: state);
            }
            if (state is ReminderSettingsError) {
              return _ErrorView(message: state.message);
            }
            return Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
              ),
            );
          },
        ),
      ),
    );
  }

  void _onStateChanged(BuildContext context, ReminderSettingsState state) {
    if (state is! ReminderSettingsLoaded) return;

    final suggestion = state.sendHourSuggestion;
    final actionError = state.actionError;
    final bloc = context.read<ReminderSettingsBloc>();

    if (suggestion != null) {
      SendHourConflictSheet.show(
        context,
        message: suggestion.message,
        options: suggestion.options,
        onSelected: (hour) => bloc.add(SendHourChanged(hour)),
      ).whenComplete(() => bloc.add(const ReminderClearFeedback()));
      return;
    }

    if (actionError != null) {
      // Alasan penolakan datang dari server apa adanya: server yang memegang
      // batasnya, jadi pesannya tidak disusun ulang di sini.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(actionError),
            backgroundColor: context.colors.ink,
          ),
        );
      bloc.add(const ReminderClearFeedback());
    }
  }
}

class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.alertCircle, size: 36, color: colors.muted),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              message,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(color: colors.muted),
            ),
            const SizedBox(height: QurafySpacing.space4),
            ElevatedButton(
              onPressed: () => context.read<ReminderSettingsBloc>().add(
                const RemindersLoadRequested(),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadedView extends StatelessWidget {
  final ReminderSettingsLoaded state;

  const _LoadedView({required this.state});

  @override
  Widget build(BuildContext context) {
    final settings = state.settings;
    final bloc = context.read<ReminderSettingsBloc>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!settings.offerAvailable)
              const _OfferUnavailableCard()
            else ...[
              const ReminderSectionHeader(title: 'PENGINGAT'),
              const SizedBox(height: QurafySpacing.space2),
              ReminderSectionCard(
                children: [
                  DailyReminderSwitchCard(
                    isActive: settings.isKindActive(ReminderKind.daily),
                    permissionGranted: state.permissionGranted,
                    onChanged: (value) => bloc.add(
                      ReminderKindToggled(
                        kind: ReminderKind.daily,
                        isActive: value,
                      ),
                    ),
                    onOpenSystemSettings:
                        NotificationPermissionService.openSystemSettings,
                  ),
                  SendHourTile(
                    settings: settings,
                    enabled: settings.isKindActive(ReminderKind.daily),
                    onHourSelected: (hour) => bloc.add(SendHourChanged(hour)),
                  ),
                  ReminderShiftNotice(settings: settings),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),
              const ReminderSectionHeader(title: 'JAM TENANG'),
              const SizedBox(height: QurafySpacing.space2),
              ReminderSectionCard(
                children: [
                  QuietHoursSection(
                    quietHours: settings.quietHours,
                    onEnabledChanged: (value) =>
                        bloc.add(QuietHoursToggled(value)),
                    onStartChanged: (minutes) =>
                        bloc.add(QuietHoursStartChanged(minutes)),
                    onEndChanged: (minutes) =>
                        bloc.add(QuietHoursEndChanged(minutes)),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),
              const ReminderSectionHeader(title: 'SAAT JEDA'),
              const SizedBox(height: QurafySpacing.space2),
              ReminderSectionCard(
                children: [
                  RemindDuringPauseTile(
                    value: settings.remindDuringPause,
                    onChanged: (value) =>
                        bloc.add(RemindDuringPauseToggled(value)),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),
              const ReminderSectionHeader(title: 'JENIS LAIN'),
              const SizedBox(height: QurafySpacing.space2),
              ReminderSectionCard(
                children: [
                  for (final kind in _otherKinds) _kindTile(context, kind),
                ],
              ),
            ],
            const SizedBox(height: QurafySpacing.space6),
          ],
        ),
      ),
    );
  }

  static const List<ReminderKind> _otherKinds = [
    ReminderKind.weekend,
    ReminderKind.behind,
  ];

  Widget _kindTile(BuildContext context, ReminderKind kind) {
    final kindState = state.settings.kindState(kind);
    final bloc = context.read<ReminderSettingsBloc>();

    // Jenis yang tidak dikirim server tidak ditampilkan sebagai baris kosong:
    // lebih baik tidak ada barisnya daripada sakelar yang tidak mengubah apa
    // pun.
    if (kindState == null) return const SizedBox.shrink();

    return ReminderKindTile(
      state: kindState,
      onChanged: (value) =>
          bloc.add(ReminderKindToggled(kind: kind, isActive: value)),
    );
  }
}

/// Ditampilkan selama pengguna belum pernah membuat rencana khatam.
///
/// Penawaran pengingat tidak ditampilkan sama sekali dalam keadaan ini —
/// bukan ditampilkan lalu dinonaktifkan — karena pengingat butuh rencana agar
/// ada yang diingatkan.
class _OfferUnavailableCard extends StatelessWidget {
  const _OfferUnavailableCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(top: QurafySpacing.space4),
      child: ReminderSectionCard(
        children: [
          Padding(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.bellOff, size: 20, color: colors.muted),
                const SizedBox(height: QurafySpacing.space3),
                Text(
                  'Pengingat menyala setelah ada rencana',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  'Pengingat mengingatkan pada bacaan harian rencana khatam. '
                  'Mulai satu rencana lebih dulu, lalu atur pengingatnya di '
                  'sini.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

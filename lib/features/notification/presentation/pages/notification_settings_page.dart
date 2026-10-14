import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/services/notification_permission_service.dart';
import 'package:qurafy_app/core/widgets/qf_paywall_bottom_sheet.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/core/widgets/qf_send_hour_conflict_sheet.dart';

import '../bloc/notification_preferences_bloc.dart';
import '../bloc/notification_preferences_event.dart';
import '../bloc/notification_preferences_state.dart';
import '../widgets/hikmah_shift_notice.dart';
import '../widgets/notification_switch_tile.dart';
import '../../../reminders/domain/entities/reminder_kind.dart';
import '../../../reminders/domain/entities/reminder_settings.dart';
import '../../../reminders/presentation/bloc/reminder_settings_bloc.dart';
import '../../../reminders/presentation/bloc/reminder_settings_event.dart';
import '../../../reminders/presentation/bloc/reminder_settings_state.dart';
import '../widgets/daily_reminder_switch_card.dart';
import '../widgets/behind_send_hour_tile.dart';
import '../widgets/quiet_hours_section.dart';
import '../widgets/reminder_kind_tile.dart';
import '../widgets/reminder_section_card.dart';
import '../widgets/reminder_shift_notice.dart';
import '../widgets/send_hour_tile.dart';

/// Halaman terpadu pengaturan pemberitahuan global (Mutiara Ayat, Pencapaian,
/// Kelompok, Pengingat Khatam, dan Jam Tenang).
class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              getIt<ReminderSettingsBloc>()
                ..add(const RemindersLoadRequested()),
        ),
        BlocProvider(
          create: (_) =>
              getIt<NotificationPreferencesBloc>()
                ..add(const NotificationPreferencesLoadRequested()),
        ),
      ],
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
          'Pemberitahuan',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: MultiBlocListener(
        listeners: [
          BlocListener<ReminderSettingsBloc, ReminderSettingsState>(
            listenWhen: (previous, current) {
              if (current is! ReminderSettingsLoaded) return false;
              if (previous is! ReminderSettingsLoaded) {
                return current.actionError != null ||
                    current.sendHourSuggestion != null;
              }
              return current.actionError != previous.actionError ||
                  current.sendHourSuggestion != previous.sendHourSuggestion;
            },
            listener: _onReminderStateChanged,
          ),
          BlocListener<
            NotificationPreferencesBloc,
            NotificationPreferencesState
          >(
            listenWhen: (previous, current) {
              if (current is! NotificationPreferencesLoaded) return false;
              if (previous is! NotificationPreferencesLoaded) {
                return current.actionError != null;
              }
              return current.actionError != previous.actionError;
            },
            listener: _onNotificationStateChanged,
          ),
        ],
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

  void _onReminderStateChanged(
    BuildContext context,
    ReminderSettingsState state,
  ) {
    if (state is! ReminderSettingsLoaded) return;

    final suggestion = state.sendHourSuggestion;
    final actionError = state.actionError;
    final bloc = context.read<ReminderSettingsBloc>();

    if (state.proRequired) {
      QfPaywallBottomSheet.show(context: context);
      bloc.add(const ReminderClearFeedback());
      return;
    }

    if (suggestion != null) {
      QfSendHourConflictSheet.show(
        context,
        message: suggestion.message,
        options: suggestion.options,
        onSelected: (hour) => bloc.add(SendHourChanged(hour)),
      ).whenComplete(() => bloc.add(const ReminderClearFeedback()));
      return;
    }

    if (actionError != null) {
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

  void _onNotificationStateChanged(
    BuildContext context,
    NotificationPreferencesState state,
  ) {
    if (state is! NotificationPreferencesLoaded) return;

    final actionError = state.actionError;
    final bloc = context.read<NotificationPreferencesBloc>();

    if (actionError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(actionError),
            backgroundColor: context.colors.ink,
          ),
        );
      bloc.add(const NotificationPreferencesClearFeedback());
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
            // Banner Ajakan Pro (atau status Qurafy Pro aktif)
            _tierBanner(context, settings),

            // SEKSI 1: MUTIARA AYAT & PENCAPAIAN
            _systemNotificationsSection(context),

            // SEKSI 2: PENGINGAT KHATAM (PERSONAL)
            if (!settings.offerAvailable)
              const _OfferUnavailableCard()
            else ...[
              const ReminderSectionHeader(title: 'PERSONAL'),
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
                  _kindTile(context, ReminderKind.weekend),
                  _kindTile(context, ReminderKind.behind),
                  BehindSendHourTile(
                    settings: settings,
                    enabled: settings.isKindActive(ReminderKind.behind),
                    onHourSelected: (hour) =>
                        bloc.add(BehindSendHourChanged(hour)),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),

              // SEKSI 3: GROUP
              const ReminderSectionHeader(title: 'GROUP'),
              const SizedBox(height: QurafySpacing.space2),
              ReminderSectionCard(children: [_groupNotificationTile(context)]),
              const SizedBox(height: QurafySpacing.space4 + 4),

              // SEKSI 4: JAM TENANG (GLOBAL)
              const ReminderSectionHeader(title: 'JAM TENANG (QUIET HOURS)'),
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
            ],
            const SizedBox(height: QurafySpacing.space6),
          ],
        ),
      ),
    );
  }

  /// Banner ajakan beralih ke Pro atau info paket aktif.
  Widget _tierBanner(BuildContext context, ReminderSettings settings) {
    final colors = context.colors;
    final typography = context.typography;
    final isPro = settings.tier == ReminderTier.pro;

    return Container(
      margin: const EdgeInsets.only(bottom: QurafySpacing.space4),
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPro ? colors.accent.withValues(alpha: 0.3) : colors.edgeSoft,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.crown, size: 20, color: colors.accent),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const QfQurafyProWordmark(fontSize: 14.0, badgeSize: 9.0),
                    if (isPro) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.0,
                          vertical: 2.0,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                        child: Text(
                          'AKTIF',
                          style: typography.caption.copyWith(
                            fontSize: 9.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: colors.accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isPro
                      ? 'Semua fitur pengingat aktif tanpa batas'
                      : 'Pengingat fleksibel & kabar tertinggal tanpa batas',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (!isPro) ...[
            const SizedBox(width: QurafySpacing.space2),
            GestureDetector(
              onTap: () => context.push(AppRouter.subscriptionPlansPath),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 8.0,
                ),
                decoration: BoxDecoration(
                  color: colors.ink,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                ),
                child: Text(
                  'Upgrade',
                  style: typography.label.copyWith(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: colors.paper,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Seksi pengaturan mutiara ayat harian dan kabar pencapaian.
  Widget _systemNotificationsSection(BuildContext context) {
    return BlocBuilder<
      NotificationPreferencesBloc,
      NotificationPreferencesState
    >(
      builder: (context, notifState) {
        if (notifState is! NotificationPreferencesLoaded) {
          return const SizedBox.shrink();
        }

        final pref = notifState.preferences;
        final notifBloc = context.read<NotificationPreferencesBloc>();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ReminderSectionHeader(title: 'MUTIARA AYAT & PENCAPAIAN'),
            const SizedBox(height: QurafySpacing.space2),
            ReminderSectionCard(
              children: [
                NotificationSwitchTile(
                  title: 'Mutiara ayat harian',
                  subtitle: 'Satu ayat pilihan setiap hari',
                  value: pref.hikmahEnabled,
                  onChanged: (val) => notifBloc.add(HikmahEnabledToggled(val)),
                ),
                if (pref.hikmahEnabled) HikmahShiftNotice(preferences: pref),
                NotificationSwitchTile(
                  title: 'Kabar pencapaian',
                  subtitle: 'Jadwal tuntas, rentetan hari, dan khatam',
                  value: pref.pencapaianEnabled,
                  onChanged: (val) =>
                      notifBloc.add(PencapaianEnabledToggled(val)),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space4 + 4),
          ],
        );
      },
    );
  }

  Widget _kindTile(BuildContext context, ReminderKind kind) {
    final kindState = state.settings.kindState(kind);
    final bloc = context.read<ReminderSettingsBloc>();

    if (kindState == null) return const SizedBox.shrink();

    return ReminderKindTile(
      state: kindState,
      onChanged: (value) =>
          bloc.add(ReminderKindToggled(kind: kind, isActive: value)),
      onLockedTap: () => QfPaywallBottomSheet.show(context: context),
    );
  }

  /// Sakelar "Kabar kelompok" yang dibaca dari preferensi notifikasi
  /// (`NotificationPreferencesBloc`), tetapi ditampilkan di dalam section
  /// "Pengingat Khatam" karena ia bagian dari ekosistem Khatam Bareng.
  Widget _groupNotificationTile(BuildContext context) {
    return BlocBuilder<
      NotificationPreferencesBloc,
      NotificationPreferencesState
    >(
      builder: (context, notifState) {
        if (notifState is! NotificationPreferencesLoaded) {
          return const SizedBox.shrink();
        }

        final pref = notifState.preferences;
        final notifBloc = context.read<NotificationPreferencesBloc>();

        return NotificationSwitchTile(
          title: 'Kabar kelompok',
          subtitle: 'Aktivitas Khatam Bareng yang kamu ikuti',
          value: pref.groupEnabled,
          onChanged: (val) => notifBloc.add(GroupEnabledToggled(val)),
        );
      },
    );
  }
}

/// Ditampilkan selama pengguna belum pernah membuat rencana khatam.
class _OfferUnavailableCard extends StatelessWidget {
  const _OfferUnavailableCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(top: QurafySpacing.space1),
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
                  'Mulai satu rencana lebih dulu, lalu atur jadwalnya di '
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

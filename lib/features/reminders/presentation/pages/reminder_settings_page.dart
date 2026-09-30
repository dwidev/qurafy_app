import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/services/notification_permission_service.dart';
import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/widgets/qf_send_hour_conflict_sheet.dart';

import '../../../notification/presentation/bloc/notification_preferences_bloc.dart';
import '../../../notification/presentation/bloc/notification_preferences_event.dart';
import '../../../notification/presentation/bloc/notification_preferences_state.dart';
import '../../../notification/presentation/widgets/hikmah_send_hour_tile.dart';
import '../../../notification/presentation/widgets/notification_switch_tile.dart';
import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_settings.dart';
import '../bloc/reminder_settings_bloc.dart';
import '../bloc/reminder_settings_event.dart';
import '../bloc/reminder_settings_state.dart';
import '../widgets/daily_reminder_switch_card.dart';
import '../widgets/quiet_hours_section.dart';
import '../widgets/remind_during_pause_tile.dart';
import '../widgets/reminder_kind_tile.dart';
import '../widgets/reminder_section_card.dart';
import '../widgets/reminder_shift_notice.dart';
import '../widgets/send_hour_tile.dart';

/// Halaman terpadu pengaturan pemberitahuan & pengingat (Khatam, Mutiara Ayat, Pencapaian, dan Jam Tenang).
class ReminderSettingsPage extends StatelessWidget {
  const ReminderSettingsPage({super.key});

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
          'Pemberitahuan & Pengingat',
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
                return current.actionError != null ||
                    current.sendHourSuggestion != null;
              }
              return current.actionError != previous.actionError ||
                  current.sendHourSuggestion != previous.sendHourSuggestion;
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

    final suggestion = state.sendHourSuggestion;
    final actionError = state.actionError;
    final bloc = context.read<NotificationPreferencesBloc>();

    if (suggestion != null) {
      QfSendHourConflictSheet.show(
        context,
        message: suggestion.message,
        options: suggestion.options,
        onSelected: (hour) => bloc.add(HikmahSendHourChanged(hour)),
      ).whenComplete(
        () => bloc.add(const NotificationPreferencesClearFeedback()),
      );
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

            // SEKSI 2: PENGINGAT BACAAN KHATAM
            if (!settings.offerAvailable)
              const _OfferUnavailableCard()
            else ...[
              const ReminderSectionHeader(title: 'PENGINGAT KHATAM'),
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
                  for (final kind in _otherKinds) _kindTile(context, kind),
                  RemindDuringPauseTile(
                    value: settings.remindDuringPause,
                    onChanged: (value) =>
                        bloc.add(RemindDuringPauseToggled(value)),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),

              // SEKSI 3: JAM TENANG (GLOBAL)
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

    if (isPro) {
      return Container(
        margin: const EdgeInsets.only(bottom: QurafySpacing.space4),
        padding: const EdgeInsets.all(QurafySpacing.space4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.accent.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(LucideIcons.crown, size: 19, color: colors.accent),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Qurafy Pro',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 14.0,
                        ),
                      ),
                      const SizedBox(width: QurafySpacing.space2),
                      const QfChip(
                        label: 'AKTIF',
                        variant: QfChipVariant.completed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Semua fitur pengingat dan kabar pencapaian aktif tanpa batas.',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Banner ajakan beralih ke Pro bagi pengguna Free
    return Container(
      margin: const EdgeInsets.only(bottom: QurafySpacing.space4),
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
        ),
        border: Border.all(
          color: colors.accent.withValues(alpha: 0.25),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.accent.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.3),
                    width: 1,
                  ),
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
                        const QfChip(
                          label: 'QURAFY PRO',
                          variant: QfChipVariant.completed,
                        ),
                        const SizedBox(width: QurafySpacing.space2),
                        Text(
                          'Paket Gratis',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: QurafySpacing.space1),
                    Text(
                      'Beralih ke Qurafy Pro',
                      style: typography.heading.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 15.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            'Buka pengingat fleksibel jelang akhir pekan, notifikasi otomatis saat '
            'bacaan tertinggal, serta nikmati kebebasan tanpa batasan kuota harian.',
            style: typography.body.copyWith(
              color: colors.body,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () =>
                  _showProUpgradeSheet(context, 'Qurafy Pro Langganan'),
              label: Text(
                'Beralih ke Pro Sekarang',
                style: typography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.paper,
                  fontSize: 13.0,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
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
                HikmahSendHourTile(
                  preferences: pref,
                  enabled: pref.hikmahEnabled,
                  onHourSelected: (hour) =>
                      notifBloc.add(HikmahSendHourChanged(hour)),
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

  static const List<ReminderKind> _otherKinds = [
    ReminderKind.weekend,
    ReminderKind.behind,
  ];

  Widget _kindTile(BuildContext context, ReminderKind kind) {
    final kindState = state.settings.kindState(kind);
    final bloc = context.read<ReminderSettingsBloc>();

    if (kindState == null) return const SizedBox.shrink();

    return ReminderKindTile(
      state: kindState,
      onChanged: (value) =>
          bloc.add(ReminderKindToggled(kind: kind, isActive: value)),
      onLockedTap: () => _showProUpgradeSheet(
        context,
        kind == ReminderKind.weekend
            ? 'Jelang akhir pekan'
            : 'Ketika tertinggal',
      ),
    );
  }

  void _showProUpgradeSheet(BuildContext context, String featureName) {
    final colors = context.colors;
    final typography = context.typography;

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(QurafySpacing.space6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.crown,
                      color: colors.accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tersedia di Qurafy Pro',
                          style: typography.heading.copyWith(
                            fontSize: 16.0,
                            fontWeight: FontWeight.bold,
                            color: colors.ink,
                          ),
                        ),
                        Text(
                          featureName,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                'Pengingat "$featureName" merupakan fitur eksklusif Qurafy Pro untuk membantu Anda menjaga konsistensi bacaan khatam ketika jadwal padat atau tertinggal.',
                style: typography.body.copyWith(
                  color: colors.body,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space6),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.ink,
                    foregroundColor: colors.paper,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Mengerti'),
                ),
              ),
            ],
          ),
        ),
      ),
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

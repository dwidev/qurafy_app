import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/errors/error_category.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/failure_copy.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/services/notification_permission_service.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_plan_surface.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';
import 'package:qurafy_app/core/widgets/qf_paywall_bottom_sheet.dart';
import 'package:qurafy_app/core/widgets/qf_error_view.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/core/widgets/qf_send_hour_conflict_sheet.dart';
import 'package:qurafy_app/core/widgets/qf_snack_bar.dart';

import 'notification_info_page.dart';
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
import '../widgets/notification_permission_overlay.dart';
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
          create: (_) => getIt<ReminderSettingsBloc>()
            ..add(
              RemindersLoadRequested(
                language: context.read<LocaleCubit>().state.code,
              ),
            ),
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

class _ReminderSettingsView extends StatefulWidget {
  const _ReminderSettingsView();

  @override
  State<_ReminderSettingsView> createState() => _ReminderSettingsViewState();
}

class _ReminderSettingsViewState extends State<_ReminderSettingsView>
    with WidgetsBindingObserver {
  bool _promptShown = false;
  bool _overlayVisible = false;
  bool _refreshingPermission = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybePromptPermission();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Saat app kembali ke depan (mis. dari Settings), baca ulang status izin.
  /// Bila sudah diberikan: tutup overlay dan muat ulang daftar reminder agar
  /// banner disclaimer hilang dan status granted dipakai.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(_refreshPermissionStatus());
  }

  Future<void> _refreshPermissionStatus() async {
    if (_refreshingPermission || !mounted) return;
    _refreshingPermission = true;
    try {
      final status = await NotificationPermissionService.status();
      if (!mounted) return;
      final granted =
          status.isGranted || status.isLimited || status.isProvisional;
      if (!granted) return;

      if (_overlayVisible) {
        _overlayVisible = false;
        final navigator = Navigator.of(context, rootNavigator: true);
        // pop langsung: overlay memasang PopScope(canPop: false), jadi
        // maybePop akan ditolak padahal izin sudah diberikan.
        if (navigator.canPop()) navigator.pop();
      }
      context.read<ReminderSettingsBloc>().add(
        RemindersLoadRequested(
          language: context.read<LocaleCubit>().state.code,
        ),
      );
    } finally {
      _refreshingPermission = false;
    }
  }

  /// Tampil sekali per pembukaan halaman. Context di sini berada DI BAWAH
  /// MultiBlocProvider, jadi ReminderSettingsBloc terlihat.
  Future<void> _maybePromptPermission() async {
    if (_promptShown) return;
    final status = await NotificationPermissionService.status();
    if (!mounted) return;
    if (status.isGranted || status.isLimited || status.isProvisional) return;
    _promptShown = true;

    final permanentlyDenied = status.isPermanentlyDenied || status.isRestricted;
    _overlayVisible = true;
    await NotificationPermissionOverlay.show(
      context,
      permanentlyDenied: permanentlyDenied,
      onAllow: () async {
        if (permanentlyDenied) {
          await NotificationPermissionService.openSystemSettings();
          return;
        }
        final result = await NotificationPermissionService.requestNow();
        if (result.isPermanentlyDenied || result.isRestricted) {
          await NotificationPermissionService.openSystemSettings();
        }
      },
    );

    _overlayVisible = false;
    if (!mounted) return;
    // Selain resume, requestNow yang langsung granted juga harus menyegarkan
    // status supaya banner hilang tanpa menunggu pindah app.
    await _refreshPermissionStatus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
          context.l10n.notifTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(LucideIcons.info, color: colors.ink, size: 20),
            tooltip: context.l10n.notifInfoTitle,
            onPressed: () => context.push(NotificationInfoPage.path),
          ),
        ],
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
              return _ErrorView(
                message: localizedFailureMessage(
                  context,
                  message: state.message,
                ),
              );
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
        onSelected: (hour) => bloc.add(
          SendHourChanged(
            hour,
            language: context.read<LocaleCubit>().state.code,
          ),
        ),
      ).whenComplete(() => bloc.add(const ReminderClearFeedback()));
      return;
    }

    if (actionError != null) {
      QfSnackBar.error(context, actionError);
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
      QfSnackBar.error(
        context,
        localizedFailureMessage(
          context,
          code: state.actionErrorCode,
          message: actionError,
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
    return QfErrorView(
      category: errorCategoryFromCode(null),
      onRetry: () => context.read<ReminderSettingsBloc>().add(
        RemindersLoadRequested(
          language: context.read<LocaleCubit>().state.code,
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
    final l10n = context.l10n;

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner full-bleed, anak pertama di dalam scroll (bukan fixed):
            // menempel di bawah app bar saat awal, lalu ikut ter-scroll.
            if (!state.permissionGranted) const NotificationSystemDisclaimer(),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: QurafySpacing.space2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _tierBanner(context, settings),

                  // SEKSI 1: MUTIARA AYAT & PENCAPAIAN
                  _systemNotificationsSection(context),

                  // SEKSI 2: PENGINGAT KHATAM (PERSONAL)
                  if (!settings.offerAvailable)
                    const _OfferUnavailableCard()
                  else ...[
                    ReminderSectionHeader(
                      title: l10n.notifSectionKhatamReminders,
                    ),
                    ReminderSectionCard(
                      dividerIndent: QfSettingsTile.horizontalPadding,
                      children: [
                        DailyReminderSwitchCard(
                          isActive: settings.isKindActive(ReminderKind.daily),
                          onChanged: (value) => bloc.add(
                            ReminderKindToggled(
                              kind: ReminderKind.daily,
                              isActive: value,
                              language: context.read<LocaleCubit>().state.code,
                            ),
                          ),
                        ),
                        SendHourTile(
                          settings: settings,
                          enabled: settings.isKindActive(ReminderKind.daily),
                          onHourSelected: (hour) => bloc.add(
                            SendHourChanged(
                              hour,
                              language: context.read<LocaleCubit>().state.code,
                            ),
                          ),
                        ),
                        ReminderShiftNotice(settings: settings),
                        _kindTile(context, ReminderKind.weekend),
                        _kindTile(context, ReminderKind.behind),
                        BehindSendHourTile(
                          settings: settings,
                          enabled: settings.isKindActive(ReminderKind.behind),
                          onHourSelected: (hour) => bloc.add(
                            BehindSendHourChanged(
                              hour,
                              language: context.read<LocaleCubit>().state.code,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: QurafySpacing.space5),

                    // SEKSI 3: GROUP
                    ReminderSectionHeader(title: l10n.notifSectionGroupKhatam),
                    ReminderSectionCard(
                      children: [_groupNotificationTile(context)],
                    ),
                    const SizedBox(height: QurafySpacing.space5),

                    // SEKSI 4: JAM TENANG (GLOBAL)
                    ReminderSectionHeader(title: l10n.notifSectionQuietHours),
                    ReminderSectionCard(
                      dividerIndent: QfSettingsTile.horizontalPadding,
                      children: [
                        QuietHoursSection(
                          quietHours: settings.quietHours,
                          onEnabledChanged: (value) => bloc.add(
                            QuietHoursToggled(
                              value,
                              language: context.read<LocaleCubit>().state.code,
                            ),
                          ),
                          onStartChanged: (minutes) => bloc.add(
                            QuietHoursStartChanged(
                              minutes,
                              language: context.read<LocaleCubit>().state.code,
                            ),
                          ),
                          onEndChanged: (minutes) => bloc.add(
                            QuietHoursEndChanged(
                              minutes,
                              language: context.read<LocaleCubit>().state.code,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: QurafySpacing.space6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Kartu Qurafy Pro — satu aksen premium di atas daftar pengaturan putih.
  ///
  /// Bila Pro belum aktif, kartu menawarkan upgrade (tombol putih [light]).
  /// Bila sudah Pro, kartu berubah menjadi penanda status yang tenang, bukan
  /// ajakan.
  Widget _tierBanner(BuildContext context, ReminderSettings settings) {
    final typography = context.typography;
    final l10n = context.l10n;
    final isPro = settings.tier == ReminderTier.pro;

    return Padding(
      padding: const EdgeInsets.only(bottom: QurafySpacing.space5),
      child: QfPlanSurface(
        padding: const EdgeInsets.all(QurafySpacing.space5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: QfQurafyProWordmark(
                    fontSize: 17.0,
                    badgeSize: 11.0,
                    textColor: Colors.white,
                  ),
                ),
                if (isPro)
                  Text(
                    l10n.notifProActiveBadge,
                    style: typography.caption.copyWith(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              isPro ? l10n.notifProActiveDesc : l10n.notifProUpgradeDesc,
              style: typography.body.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            if (!isPro) ...[
              const SizedBox(height: QurafySpacing.space4),
              QfButton(
                onPressed: () => context.push(AppRouter.subscriptionPlansPath),
                variant: QfButtonVariant.light,
                size: QfButtonSize.sm,
                pill: true,
                label: l10n.notifUpgradeToPro,
                icon: LucideIcons.crown,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Seksi pengaturan mutiara ayat harian dan kabar pencapaian.
  Widget _systemNotificationsSection(BuildContext context) {
    final l10n = context.l10n;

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
            ReminderSectionHeader(title: l10n.notifSectionWisdomAchievements),
            ReminderSectionCard(
              dividerIndent: QfSettingsTile.horizontalPadding,
              children: [
                NotificationSwitchTile(
                  title: l10n.notifHikmahTitle,
                  subtitle: l10n.notifHikmahSubtitle,
                  value: pref.hikmahEnabled,
                  onChanged: (val) => notifBloc.add(HikmahEnabledToggled(val)),
                ),
                if (pref.hikmahEnabled) HikmahShiftNotice(preferences: pref),
                NotificationSwitchTile(
                  title: l10n.notifAchievementsTitle,
                  subtitle: l10n.notifAchievementsSubtitle,
                  value: pref.pencapaianEnabled,
                  onChanged: (val) =>
                      notifBloc.add(PencapaianEnabledToggled(val)),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space5),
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
      onChanged: (value) => bloc.add(
        ReminderKindToggled(
          kind: kind,
          isActive: value,
          language: context.read<LocaleCubit>().state.code,
        ),
      ),
      onLockedTap: () => QfPaywallBottomSheet.show(context: context),
    );
  }

  /// Sakelar "Kabar kelompok" yang dibaca dari preferensi notifikasi
  /// (`NotificationPreferencesBloc`), tetapi ditampilkan di dalam section
  /// "Pengingat Khatam" karena ia bagian dari ekosistem Khatam Bareng.
  Widget _groupNotificationTile(BuildContext context) {
    final l10n = context.l10n;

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
          title: l10n.notifGroupTitle,
          subtitle: l10n.notifGroupSubtitle,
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
    final l10n = context.l10n;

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
                  l10n.notifNoPlanTitle,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  l10n.notifNoPlanBody,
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

/// Satu disclaimer di bawah kartu Pro: notifikasi sistem mati, jadi push
/// tidak akan muncul sampai izin diberikan. Daftar notifikasi di aplikasi
/// tetap berjalan. Bisa diketuk untuk membuka Pengaturan sistem.
class NotificationSystemDisclaimer extends StatelessWidget {
  /// Callback opsional untuk test; bila kosong, widget meminta izin sendiri.
  final VoidCallback? onAllow;

  const NotificationSystemDisclaimer({super.key, this.onAllow});

  /// Minta izin bila masih bisa; kalau sudah ditolak permanen, buka Pengaturan.
  Future<void> _requestPermission(BuildContext context) async {
    final bloc = context.read<ReminderSettingsBloc>();
    final language = context.read<LocaleCubit>().state.code;

    final status = await NotificationPermissionService.status();
    if (!context.mounted) return;
    if (status.isGranted || status.isLimited || status.isProvisional) return;
    if (status.isPermanentlyDenied || status.isRestricted) {
      await NotificationPermissionService.openSystemSettings();
      return;
    }

    final result = await NotificationPermissionService.requestNow();
    if (!context.mounted) return;
    if (result.isPermanentlyDenied || result.isRestricted) {
      await NotificationPermissionService.openSystemSettings();
      return;
    }
    if (result.isGranted || result.isLimited || result.isProvisional) {
      bloc.add(RemindersLoadRequested(language: language));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    // Warning strip full-bleed tepat di bawah app bar: tanpa padding luar,
    // tanpa radius, tanpa border/shadow. Warna tint warning lembut di atas
    // permukaan, bukan putih polos.
    return Container(
      width: double.infinity,
      // Tanpa margin kiri/kanan/atas; hanya jarak bawah supaya banner tidak
      // menempel ke kartu Pro.
      margin: const EdgeInsets.only(bottom: QurafySpacing.space4),
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          colors.warning.withValues(alpha: 0.12),
          colors.surface,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              LucideIcons.triangleAlert,
              size: 18.0,
              color: colors.warning,
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: QurafySpacing.space1),
              child: Text(
                l10n.notifPermissionDeniedHint,
                style: typography.label.copyWith(color: colors.body),
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space1),
          TextButton(
            key: const ValueKey('notif_permission_allow_action'),
            onPressed: onAllow ?? () => _requestPermission(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(44.0, 44.0),
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space2,
              ),
              foregroundColor: colors.warning,
            ),
            child: Text(l10n.notifPermissionDialogAllow),
          ),
        ],
      ),
    );
  }
}

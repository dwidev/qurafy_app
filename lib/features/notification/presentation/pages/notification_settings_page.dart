import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';
import 'package:qurafy_app/core/widgets/qf_send_hour_conflict_sheet.dart';

import '../bloc/notification_preferences_bloc.dart';
import '../bloc/notification_preferences_event.dart';
import '../bloc/notification_preferences_state.dart';
import '../widgets/hikmah_send_hour_tile.dart';
import '../widgets/notification_section_card.dart';
import '../widgets/notification_switch_tile.dart';

/// Pengaturan pemberitahuan sistem: mutiara ayat dan pencapaian.
///
/// Pengingat tinggal di layar terpisah (`/settings/reminders`); yang diatur di
/// sini hanya yang lahir dari pemberitahuan, bukan dari rencana khatam.
class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<NotificationPreferencesBloc>()
            ..add(const NotificationPreferencesLoadRequested()),
      child: const _NotificationSettingsView(),
    );
  }
}

class _NotificationSettingsView extends StatelessWidget {
  const _NotificationSettingsView();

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
          'Mutiara Ayat & Pencapaian',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body:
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
            listener: _onStateChanged,
            child:
                BlocBuilder<
                  NotificationPreferencesBloc,
                  NotificationPreferencesState
                >(
                  builder: (context, state) {
                    if (state is NotificationPreferencesLoaded) {
                      return _LoadedView(state: state);
                    }
                    if (state is NotificationPreferencesError) {
                      return _ErrorView(message: state.message);
                    }
                    return Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.accent,
                        ),
                      ),
                    );
                  },
                ),
          ),
    );
  }

  void _onStateChanged(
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
              onPressed: () => context.read<NotificationPreferencesBloc>().add(
                const NotificationPreferencesLoadRequested(),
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
  final NotificationPreferencesLoaded state;

  const _LoadedView({required this.state});

  @override
  Widget build(BuildContext context) {
    final preferences = state.preferences;
    final bloc = context.read<NotificationPreferencesBloc>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const NotificationSectionHeader(title: 'MUTIARA AYAT'),
            const SizedBox(height: QurafySpacing.space2),
            NotificationSectionCard(
              children: [
                NotificationSwitchTile(
                  title: 'Mutiara ayat harian',
                  subtitle: 'Satu ayat pilihan setiap hari',
                  value: preferences.hikmahEnabled,
                  onChanged: (value) => bloc.add(HikmahEnabledToggled(value)),
                ),
                HikmahSendHourTile(
                  preferences: preferences,
                  enabled: preferences.hikmahEnabled,
                  onHourSelected: (hour) =>
                      bloc.add(HikmahSendHourChanged(hour)),
                ),
                if (preferences.hikmahEnabled)
                  HikmahShiftNotice(preferences: preferences),
              ],
            ),
            const SizedBox(height: QurafySpacing.space4 + 4),
            const NotificationSectionHeader(title: 'PENCAPAIAN'),
            const SizedBox(height: QurafySpacing.space2),
            NotificationSectionCard(
              children: [
                NotificationSwitchTile(
                  title: 'Kabar pencapaian',
                  subtitle: 'Jadwal tuntas, rentetan hari, dan khatam',
                  value: preferences.pencapaianEnabled,
                  onChanged: (value) =>
                      bloc.add(PencapaianEnabledToggled(value)),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space4 + 4),
            const NotificationSectionHeader(title: 'JAM TENANG'),
            const SizedBox(height: QurafySpacing.space2),
            NotificationSectionCard(children: [_quietHoursTile(context)]),
            const SizedBox(height: QurafySpacing.space6),
          ],
        ),
      ),
    );
  }

  /// Jam tenang ditampilkan tanpa kendali pengubahan: ia milik pengaturan
  /// pengingat, dan menawarkan pengubahannya di dua tempat akan membuat satu
  /// nilai punya dua pemilik.
  Widget _quietHoursTile(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final preferences = state.preferences;

    final window = preferences.hasQuietHoursWindow
        ? '${preferences.quietHoursStartTime} – ${preferences.quietHoursEndTime}'
        : 'Mati';

    return QfSettingsTile(
      title: 'Jam tenang',
      subtitle: preferences.hasQuietHoursWindow
          ? 'Diatur di pengaturan pengingat'
          : 'Tidak ada jam tenang',
      trailing: Text(
        window,
        style: typography.body.copyWith(
          color: colors.ink,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

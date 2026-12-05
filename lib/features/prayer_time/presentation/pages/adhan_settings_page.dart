import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_segmented_tabs.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/adhan_settings.dart';
import '../bloc/adhan_bloc.dart';
import '../bloc/adhan_event.dart';
import '../bloc/adhan_state.dart';
import '../widgets/adhan_controls.dart';

/// Pengaturan suara waktu sholat.
///
/// Susunan mengikuti satu alur baca: keadaan sekarang (kartu status), cara
/// berbunyi (mode), waktu yang dinotifikasi, lalu pemutaran di dalam aplikasi.
/// Angka dan nama waktu dibaca dari preferensi, bukan ditulis ulang di UI.
class AdhanSettingsPage extends StatelessWidget {
  const AdhanSettingsPage({super.key});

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
          context.l10n.prayerAdhanSettingsTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<AdhanBloc, AdhanState>(
        buildWhen: (previous, current) => previous != current,
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return _AdhanSettingsView(state: state);
        },
      ),
    );
  }
}

class _AdhanSettingsView extends StatelessWidget {
  final AdhanState state;

  const _AdhanSettingsView({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AdhanBloc>();
    final settings = state.settings;
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final language = context.read<LocaleCubit>().state.code;
    final noticeText = _resolveNotice(l10n);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space2,
        QurafySpacing.space4,
        QurafySpacing.space8,
      ),
      children: [
        if (noticeText != null) ...[
          _NoticeCard(
            message: noticeText,
            onDismiss: () => bloc.add(const AdhanNoticeDismissed()),
          ),
          const SizedBox(height: QurafySpacing.space4),
        ],
        _StatusCard(
          settings: settings,
          audioAvailable: state.audioAvailable,
          onEnabledChanged: (value) => bloc.add(
            AdhanSettingsChanged(
              settings.copyWith(enabled: value),
              language: language,
            ),
          ),
        ),
        if (settings.enabled) ...[
          const SizedBox(height: QurafySpacing.space6),
          QfSectionLabel(l10n.prayerSoundModeSection),
          const SizedBox(height: QurafySpacing.space2),
          QfSegmentedTabs(
            labels: [
              l10n.prayerModeAdhan,
              l10n.prayerModeVibrate,
              l10n.prayerModeSilent,
            ],
            selectedIndex: settings.mode.index,
            height: 44.0,
            onChanged: (index) => bloc.add(
              AdhanSettingsChanged(
                settings.copyWith(mode: PrayerSoundMode.values[index]),
                language: language,
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            _modeDescription(l10n, settings.mode),
            style: typography.caption.copyWith(
              fontSize: 12.5,
              height: 1.4,
              color: colors.muted,
            ),
          ),
        ],
        const SizedBox(height: QurafySpacing.space6),
        QfSectionLabel(l10n.prayerNotifiedTimesSection),
        const SizedBox(height: QurafySpacing.space2),
        Opacity(
          opacity: settings.enabled ? 1 : 0.5,
          child: _SectionCard(
            children: [
              PrayerAlarmToggles(
                settings: settings,
                onChanged: (next) =>
                    bloc.add(AdhanSettingsChanged(next, language: language)),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space6),
        QfSectionLabel(l10n.prayerPlaybackSection),
        const SizedBox(height: QurafySpacing.space2),
        _SectionCard(
          children: [
            QfSettingsTile(
              title: l10n.prayerFullAdhanInAppTitle,
              subtitle: state.audioAvailable
                  ? l10n.prayerFullAdhanInAppSubtitle
                  : l10n.prayerAudioUnavailableSubtitle,
              trailing: Switch.adaptive(
                value: settings.playFullAdhanInApp && state.audioAvailable,
                onChanged: settings.enabled && state.audioAvailable
                    ? (value) => bloc.add(
                        AdhanSettingsChanged(
                          settings.copyWith(playFullAdhanInApp: value),
                          language: language,
                        ),
                      )
                    : null,
              ),
            ),
            if (settings.enabled && state.needsExactAlarm)
              QfSettingsTile(
                title: l10n.prayerExactAlarmTitle,
                subtitle: l10n.prayerExactAlarmSubtitle,
                trailing: QfButton(
                  label: l10n.prayerAllowAction,
                  size: QfButtonSize.sm,
                  onPressed: () => bloc.add(
                    AdhanExactAlarmPermissionRequested(language: language),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space4),
        Text(
          l10n.prayerAttribution,
          style: typography.caption.copyWith(
            fontSize: 11.5,
            color: colors.faint,
          ),
        ),
        if (kDebugMode) ...[
          const SizedBox(height: QurafySpacing.space6),
          QfSectionLabel(l10n.prayerTestingSection),
          const SizedBox(height: QurafySpacing.space2),
          _SectionCard(
            children: [
              QfSettingsTile(
                title: l10n.prayerTestNotificationTitle,
                subtitle: l10n.prayerTestNotificationSubtitle,
                trailing: QfButton(
                  label: l10n.prayerTestAction,
                  size: QfButtonSize.sm,
                  variant: QfButtonVariant.ghost,
                  onPressed: () =>
                      bloc.add(AdhanTestScheduled(language: language)),
                ),
              ),
              QfSettingsTile(
                title: l10n.prayerTestPlayTitle,
                subtitle: l10n.prayerTestPlaySubtitle,
                trailing: QfButton(
                  label: l10n.prayerPlayAction,
                  size: QfButtonSize.sm,
                  variant: QfButtonVariant.ghost,
                  onPressed: () => bloc.add(const AdhanTestPlayRequested()),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String? _resolveNotice(AppLocalizations l10n) {
    return switch (state.noticeType) {
      AdhanNoticeType.audioMissingOnLoad => l10n.prayerNoticeAudioMissingOnLoad,
      AdhanNoticeType.audioMissingOnPlay => l10n.prayerNoticeAudioMissingOnPlay,
      AdhanNoticeType.testScheduled => l10n.prayerNoticeTestScheduled,
      null => state.notice,
    };
  }

  String _modeDescription(AppLocalizations l10n, PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return l10n.prayerModeAdhanDesc;
      case PrayerSoundMode.vibrateOnly:
        return l10n.prayerModeVibrateDesc;
      case PrayerSoundMode.silent:
        return l10n.prayerModeSilentDesc;
    }
  }
}

/// Kartu keadaan: satu-satunya titik fokus halaman.
///
/// Warna aksen dipakai hanya saat fitur menyala, jadi mata langsung membaca
/// "aktif atau tidak" sebelum detail lain.
class _StatusCard extends StatelessWidget {
  final AdhanSettings settings;
  final bool audioAvailable;
  final ValueChanged<bool> onEnabledChanged;

  const _StatusCard({
    required this.settings,
    required this.audioAvailable,
    required this.onEnabledChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final enabled = settings.enabled;

    return QfSurfaceCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space4,
      ),
      child: Row(
        children: [
          Container(
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(
              color: enabled ? colors.accentSoft : colors.edgeSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              enabled ? LucideIcons.volume2 : LucideIcons.volumeX,
              size: 20,
              color: enabled ? colors.accent : colors.muted,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.prayerAdhanStatusTitle,
                  style: typography.body.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  enabled
                      ? l10n.prayerAdhanStatusActive(
                          _modeLabel(l10n, settings.mode),
                          settings.activePrayers.length,
                        )
                      : l10n.prayerAdhanStatusOff,
                  style: typography.caption.copyWith(
                    fontSize: 12.5,
                    color: enabled ? colors.body : colors.muted,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(value: enabled, onChanged: onEnabledChanged),
        ],
      ),
    );
  }

  String _modeLabel(AppLocalizations l10n, PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return l10n.prayerModeAdhan;
      case PrayerSoundMode.vibrateOnly:
        return l10n.prayerModeVibrate;
      case PrayerSoundMode.silent:
        return l10n.prayerModeSilent;
    }
  }
}

class _SectionCard extends StatelessWidget {
  final List<Widget> children;

  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfSurfaceCard(
      radius: 16,
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              Divider(color: colors.edgeSoft, height: 1, thickness: 1),
            children[index],
          ],
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _NoticeCard({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      radius: 14,
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space2,
        QurafySpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(LucideIcons.info, size: 16, color: colors.muted),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Text(
              message,
              style: typography.caption.copyWith(
                fontSize: 12.5,
                color: colors.muted,
                height: 1.4,
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.commonClose,
            visualDensity: VisualDensity.compact,
            icon: Icon(LucideIcons.x, size: 15, color: colors.faint),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

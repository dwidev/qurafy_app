import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/chips/qf_coming_soon_badge.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/adhan_settings.dart';
import '../bloc/adhan_bloc.dart';
import '../bloc/adhan_event.dart';
import '../bloc/adhan_state.dart';
import '../widgets/adhan_controls.dart';

/// Pengaturan suara waktu sholat.
///
/// Hierarki layar mengikuti alur keputusan pengguna: keputusan utama suara dan
/// mode berbunyi di kartu fokal paling atas, daftar lima waktu sholat yang
/// terbaca jelas di tengah, preferensi pemutaran dan atribusi di bawahnya,
/// serta area pengujian debug yang dipisah secara visual di paling bawah.
class AdhanSettingsPage extends StatelessWidget {
  const AdhanSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          tooltip: l10n.prayerBackTooltip,
          constraints: const BoxConstraints(minWidth: 48.0, minHeight: 48.0),
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          l10n.prayerAdhanSettingsTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<AdhanBloc, AdhanState>(
        buildWhen: (previous, current) => previous != current,
        builder: (context, state) {
          if (state.isLoading) {
            return _LoadingView(label: l10n.prayerLoadingSettings);
          }
          return _AdhanSettingsView(state: state);
        },
      ),
    );
  }
}

/// Tampilan memuat yang terbaca oleh pengguna awas maupun pembaca layar.
class _LoadingView extends StatelessWidget {
  final String label;

  const _LoadingView({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Semantics(
        liveRegion: true,
        child: Padding(
          padding: QurafySpacing.all6,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: colors.accent),
              const SizedBox(height: QurafySpacing.space3),
              Text(
                label,
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  fontSize: 13.0,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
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
    final canToggleFullAdhan = settings.enabled && state.audioAvailable;
    final activePrayerCount = settings.enabled
        ? settings.activePrayers.length
        : 0;
    final isLargeText = MediaQuery.textScalerOf(context).scale(15.0) >= 21.0;
    final activeCountText = Text(
      l10n.prayerActiveTimesCount(
        activePrayerCount,
        AdhanSettings.fivePrayers.length,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: isLargeText ? TextAlign.start : TextAlign.end,
      style: typography.caption.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: settings.enabled ? colors.accentDeep : colors.muted,
      ),
    );

    return SafeArea(
      top: false,
      child: ListView(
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
          _PrimaryDecisionCard(
            settings: settings,
            onEnabledChanged: (value) => bloc.add(
              AdhanSettingsChanged(
                settings.copyWith(enabled: value),
                language: language,
              ),
            ),
            onModeChanged: (mode) => bloc.add(
              AdhanSettingsChanged(
                settings.copyWith(mode: mode),
                language: language,
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),
          QfSectionLabel(
            l10n.prayerNotifiedTimesSection,
            trailing: isLargeText ? null : activeCountText,
          ),
          if (isLargeText) ...[
            const SizedBox(height: QurafySpacing.space1),
            activeCountText,
          ],
          const SizedBox(height: QurafySpacing.space2),
          _FlatSectionCard(
            children: [
              if (!settings.enabled)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: QurafySpacing.space4,
                    vertical: QurafySpacing.space3,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.prayerTurnOnToCustomize,
                      style: typography.caption.copyWith(
                        fontSize: 12.5,
                        color: colors.muted,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              PrayerAlarmToggles(
                settings: settings,
                onChanged: (next) =>
                    bloc.add(AdhanSettingsChanged(next, language: language)),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space6),
          QfSectionLabel(l10n.prayerPlaybackSection),
          const SizedBox(height: QurafySpacing.space2),
          _FlatSectionCard(
            children: [
              _SwitchSettingRow(
                title: l10n.prayerFullAdhanInAppTitle,
                subtitle: state.audioAvailable
                    ? l10n.prayerFullAdhanInAppSubtitle
                    : l10n.prayerAudioUnavailableSubtitle,
                semanticLabel: l10n.prayerFullAdhanSwitchSemantic,
                value: settings.playFullAdhanInApp && state.audioAvailable,
                isEnabled: canToggleFullAdhan,
                onChanged: canToggleFullAdhan
                    ? (value) => bloc.add(
                        AdhanSettingsChanged(
                          settings.copyWith(playFullAdhanInApp: value),
                          language: language,
                        ),
                      )
                    : null,
              ),
              _MuezzinInfoRow(
                title: l10n.prayerMuezzinTitle,
                subtitle: l10n.prayerMuezzinCurrent,
              ),
              if (settings.enabled && state.needsExactAlarm)
                _ActionSettingRow(
                  title: l10n.prayerExactAlarmTitle,
                  subtitle: l10n.prayerExactAlarmSubtitle,
                  actionLabel: l10n.prayerAllowAction,
                  actionIcon: LucideIcons.clock,
                  onPressed: () => bloc.add(
                    AdhanExactAlarmPermissionRequested(language: language),
                  ),
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space1,
            ),
            child: Text(
              l10n.prayerAttribution,
              style: typography.caption.copyWith(
                fontSize: 12.0,
                color: colors.muted,
                height: 1.4,
              ),
            ),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: QurafySpacing.space8),
            Divider(color: colors.edge, height: 1.0, thickness: 1.0),
            const SizedBox(height: QurafySpacing.space5),
            QfSectionLabel(
              l10n.prayerTestingSection,
              trailing: isLargeText
                  ? null
                  : _DebugTag(label: l10n.prayerDebugOnlyLabel),
            ),
            if (isLargeText) ...[
              const SizedBox(height: QurafySpacing.space1),
              Align(
                alignment: Alignment.centerLeft,
                child: _DebugTag(label: l10n.prayerDebugOnlyLabel),
              ),
            ],
            const SizedBox(height: QurafySpacing.space2),
            _FlatSectionCard(
              borderColor: colors.edge,
              children: [
                _ActionSettingRow(
                  title: l10n.prayerTestNotificationTitle,
                  subtitle: l10n.prayerTestNotificationSubtitle,
                  actionLabel: l10n.prayerTestAction,
                  actionIcon: LucideIcons.bellRing,
                  onPressed: () =>
                      bloc.add(AdhanTestScheduled(language: language)),
                ),
                _ActionSettingRow(
                  title: l10n.prayerTestPlayTitle,
                  subtitle: l10n.prayerTestPlaySubtitle,
                  actionLabel: l10n.prayerPlayAction,
                  actionIcon: LucideIcons.play,
                  onPressed: () => bloc.add(const AdhanTestPlayRequested()),
                ),
              ],
            ),
          ],
        ],
      ),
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
}

/// Kartu keputusan utama: sakelar induk suara sholat dan pilihan cara berbunyi.
///
/// Menjadi satu-satunya permukaan yang terangkat di halaman agar mata langsung
/// menuju keputusan paling penting. Gradasi `heroGradientStart -> heroGradientEnd`
/// hanya tampil saat fitur aktif, memberi perbedaan keadaan yang tegas tanpa
/// mengorbankan kontras teks.
class _PrimaryDecisionCard extends StatelessWidget {
  final AdhanSettings settings;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<PrayerSoundMode> onModeChanged;

  const _PrimaryDecisionCard({
    required this.settings,
    required this.onEnabledChanged,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final enabled = settings.enabled;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return QfSurfaceCard(
      radius: 20.0,
      gradient: enabled
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.heroGradientStart, colors.heroGradientEnd],
            )
          : null,
      border: Border.all(
        color: enabled
            ? colors.accentDeep.withValues(alpha: 0.24)
            : colors.edgeSoft,
        width: 1.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            excludeFromSemantics: true,
            onTap: () => onEnabledChanged(!enabled),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72.0),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  QurafySpacing.space4,
                  QurafySpacing.space4,
                  QurafySpacing.space3,
                  QurafySpacing.space4,
                ),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 44.0,
                        height: 44.0,
                        decoration: BoxDecoration(
                          color: enabled ? colors.accentSoft : colors.edgeSoft,
                          borderRadius: BorderRadius.circular(14.0),
                        ),
                        child: Icon(
                          enabled
                              ? _modeIcon(settings.mode)
                              : LucideIcons.volumeX,
                          size: 20.0,
                          color: enabled ? colors.accentDeep : colors.body,
                        ),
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
                              fontSize: 16.0,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 3.0),
                          Text(
                            enabled
                                ? l10n.prayerAdhanStatusActive(
                                    _modeLabel(l10n, settings.mode),
                                    settings.activePrayers.length,
                                  )
                                : l10n.prayerAdhanStatusOff,
                            style: typography.label.copyWith(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w500,
                              color: enabled ? colors.accentDeep : colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space2),
                    Semantics(
                      label: l10n.prayerMasterSwitchSemantic,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48.0,
                          minHeight: 48.0,
                        ),
                        child: Center(
                          child: Switch.adaptive(
                            value: enabled,
                            activeTrackColor: colors.accent,
                            onChanged: onEnabledChanged,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: reduceMotion ? Duration.zero : QurafyTheme.motionBase,
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: enabled
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Divider(
                        color: colors.edgeSoft,
                        height: 1.0,
                        thickness: 1.0,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(QurafySpacing.space4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            QfSectionLabel(l10n.prayerSoundModeSection),
                            const SizedBox(height: QurafySpacing.space3),
                            for (
                              var index = 0;
                              index < PrayerSoundMode.values.length;
                              index++
                            ) ...[
                              if (index > 0)
                                const SizedBox(height: QurafySpacing.space2),
                              _SoundModeOption(
                                mode: PrayerSoundMode.values[index],
                                title: _modeLabel(
                                  l10n,
                                  PrayerSoundMode.values[index],
                                ),
                                description: _modeDescription(
                                  l10n,
                                  PrayerSoundMode.values[index],
                                ),
                                icon: _modeIcon(PrayerSoundMode.values[index]),
                                isSelected:
                                    settings.mode ==
                                    PrayerSoundMode.values[index],
                                onTap: () => onModeChanged(
                                  PrayerSoundMode.values[index],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  IconData _modeIcon(PrayerSoundMode mode) {
    return switch (mode) {
      PrayerSoundMode.adhan => LucideIcons.volume2,
      PrayerSoundMode.vibrateOnly => LucideIcons.vibrate,
      PrayerSoundMode.silent => LucideIcons.bellOff,
    };
  }

  String _modeLabel(AppLocalizations l10n, PrayerSoundMode mode) {
    return switch (mode) {
      PrayerSoundMode.adhan => l10n.prayerModeAdhan,
      PrayerSoundMode.vibrateOnly => l10n.prayerModeVibrate,
      PrayerSoundMode.silent => l10n.prayerModeSilent,
    };
  }

  String _modeDescription(AppLocalizations l10n, PrayerSoundMode mode) {
    return switch (mode) {
      PrayerSoundMode.adhan => l10n.prayerModeAdhanDesc,
      PrayerSoundMode.vibrateOnly => l10n.prayerModeVibrateDesc,
      PrayerSoundMode.silent => l10n.prayerModeSilentDesc,
    };
  }
}

/// Satu opsi mode bunyi bergaya radio dengan penjelasan langsung terbaca.
///
/// Menyusun tiga mode secara vertikal menjaga target sentuh di atas 56dp dan
/// mencegah teks terpotong saat ukuran huruf sistem diperbesar hingga 200%.
class _SoundModeOption extends StatelessWidget {
  final PrayerSoundMode mode;
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SoundModeOption({
    required this.mode,
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final borderRadius = BorderRadius.circular(14.0);

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: '$title. $description',
      child: Material(
        color: colors.surface,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : QurafyTheme.motionFast,
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 56.0),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space3,
              vertical: QurafySpacing.space3,
            ),
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(
                color: isSelected ? colors.accentDeep : colors.edge,
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    icon,
                    size: 18.0,
                    color: isSelected ? colors.accentDeep : colors.body,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: typography.body.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          description,
                          style: typography.caption.copyWith(
                            fontSize: 12.5,
                            color: colors.muted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                ExcludeSemantics(
                  child: Container(
                    width: 20.0,
                    height: 20.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? colors.accentDeep : null,
                      border: isSelected
                          ? null
                          : Border.all(color: colors.muted, width: 1.5),
                    ),
                    child: isSelected
                        ? Icon(
                            LucideIcons.check,
                            size: 12.0,
                            color: colors.onAccent,
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu datar berbingkai tipis untuk kelompok pengaturan sekunder.
class _FlatSectionCard extends StatelessWidget {
  final List<Widget> children;
  final Color? borderColor;

  const _FlatSectionCard({required this.children, this.borderColor});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfSurfaceCard(
      radius: 18.0,
      border: Border.all(color: borderColor ?? colors.edgeSoft, width: 1.0),
      shadow: const [],
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              Divider(color: colors.edgeSoft, height: 1.0, thickness: 1.0),
            children[index],
          ],
        ],
      ),
    );
  }
}

/// Baris sakelar pengaturan dengan area sentuh penuh dan label pembaca layar.
class _SwitchSettingRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String semanticLabel;
  final bool value;
  final bool isEnabled;
  final ValueChanged<bool>? onChanged;

  const _SwitchSettingRow({
    required this.title,
    required this.subtitle,
    required this.semanticLabel,
    required this.value,
    required this.isEnabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      excludeFromSemantics: true,
      onTap: onChanged != null ? () => onChanged!(!value) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space3,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: typography.body.copyWith(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w600,
                        color: isEnabled ? colors.ink : colors.muted,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      subtitle,
                      style: typography.caption.copyWith(
                        fontSize: 12.5,
                        color: colors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Semantics(
                label: semanticLabel,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48.0,
                    minHeight: 48.0,
                  ),
                  child: Center(
                    child: Switch.adaptive(
                      value: value,
                      activeTrackColor: colors.accent,
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris informasi pilihan muadzin saat ini disertai lencana segera hadir.
class _MuezzinInfoRow extends StatelessWidget {
  final String title;
  final String subtitle;

  const _MuezzinInfoRow({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: QurafySpacing.space2,
                runSpacing: QurafySpacing.space1,
                children: [
                  Text(
                    title,
                    style: typography.body.copyWith(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                      height: 1.3,
                    ),
                  ),
                  const QfComingSoonBadge(),
                ],
              ),
              const SizedBox(height: 3.0),
              Text(
                subtitle,
                style: typography.caption.copyWith(
                  fontSize: 12.5,
                  color: colors.muted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris pengaturan bertombol aksi selebar kartu setinggi 48dp.
class _ActionSettingRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback onPressed;

  const _ActionSettingRow({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.actionIcon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: typography.body.copyWith(
              fontSize: 15.0,
              fontWeight: FontWeight.w600,
              color: colors.ink,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 3.0),
          Text(
            subtitle,
            style: typography.caption.copyWith(
              fontSize: 12.5,
              color: colors.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          QfButton(
            label: actionLabel,
            icon: actionIcon,
            size: QfButtonSize.lg,
            variant: QfButtonVariant.secondary,
            expand: true,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

/// Penanda ringkas untuk membedakan area pengujian khusus build debug.
class _DebugTag extends StatelessWidget {
  final String label;

  const _DebugTag({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space2,
        vertical: 3.0,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: typography.caption.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: colors.body,
        ),
      ),
    );
  }
}

/// Catatan sekali tampil dengan tombol tutup 48dp dan pengumuman pembaca layar.
class _NoticeCard extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _NoticeCard({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      liveRegion: true,
      child: QfSurfaceCard(
        radius: 16.0,
        border: Border.all(color: colors.edge, width: 1.0),
        shadow: const [],
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space2,
          QurafySpacing.space1,
          QurafySpacing.space2,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(LucideIcons.info, size: 18.0, color: colors.body),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                message,
                style: typography.body.copyWith(
                  fontSize: 13.0,
                  color: colors.body,
                  height: 1.4,
                ),
              ),
            ),
            IconButton(
              tooltip: context.l10n.commonClose,
              constraints: const BoxConstraints(
                minWidth: 48.0,
                minHeight: 48.0,
              ),
              icon: Icon(LucideIcons.x, size: 18.0, color: colors.body),
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

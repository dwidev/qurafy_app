import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/adhan_settings.dart';
import '../bloc/adhan_bloc.dart';
import '../bloc/adhan_event.dart';
import '../bloc/adhan_state.dart';
import '../widgets/adhan_controls.dart';

/// Pengaturan suara waktu sholat memakai kartu Qurafy standar.
///
/// Mengikuti pola `SettingsPage`: latar `paper`, tiap kelompok dibungkus satu
/// `QfSurfaceCard` (dengan `qfCardShadow` bawaan) yang didahului `QfSectionLabel`,
/// pemisah internal 1px `edgeSoft`, tiga skala tipografi token (`heading`,
/// `body`, `label`), dan satu warna aksen (`accent`) untuk kontrol aktif.
class AdhanSettingsPage extends StatelessWidget {
  const AdhanSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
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
            fontWeight: FontWeight.w500,
            color: colors.ink,
            letterSpacing: -0.2,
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
                style: typography.label.copyWith(
                  fontWeight: FontWeight.w400,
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
      style: typography.label.copyWith(
        fontWeight: FontWeight.w400,
        color: colors.muted,
      ),
    );

    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space4,
          QurafySpacing.space4,
          QurafySpacing.space6,
        ),
        children: [
          if (noticeText != null) ...[
            _NoticeRow(
              message: noticeText,
              onDismiss: () => bloc.add(const AdhanNoticeDismissed()),
            ),
            const SizedBox(height: QurafySpacing.space4),
          ],
          QfSectionLabel(l10n.prayerAdhanSoundSection),
          const SizedBox(height: QurafySpacing.space1),
          _AdhanSettingsGroup(
            children: [
              _SwitchSettingRow(
                title: l10n.prayerAdhanStatusTitle,
                semanticLabel: l10n.prayerMasterSwitchSemantic,
                value: settings.enabled,
                isEnabled: true,
                onChanged: (value) => bloc.add(
                  AdhanSettingsChanged(
                    settings.copyWith(enabled: value),
                    language: language,
                  ),
                ),
              ),
              if (settings.enabled)
                _ValueSettingRow(
                  title: l10n.prayerSoundModeSection,
                  value: _modeLabel(l10n, settings.mode),
                  isLargeText: isLargeText,
                  onTap: () =>
                      _showSoundModePicker(context, bloc, settings, language),
                ),
            ],
          ),
          if (!settings.enabled) ...[
            const SizedBox(height: QurafySpacing.space2),
            Padding(
              padding: QurafySpacing.horizontal1,
              child: Text(
                l10n.prayerTurnOnToCustomize,
                style: typography.label.copyWith(
                  fontWeight: FontWeight.w400,
                  color: colors.muted,
                ),
              ),
            ),
          ],
          const SizedBox(height: QurafySpacing.space6),
          _SectionHeader(
            title: l10n.prayerNotifiedTimesSection,
            trailing: activeCountText,
            isLargeText: isLargeText,
          ),
          const SizedBox(height: QurafySpacing.space1),
          _AdhanSettingsGroup(
            children: [
              PrayerAlarmToggles(
                settings: settings,
                onChanged: (next) =>
                    bloc.add(AdhanSettingsChanged(next, language: language)),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space6),
          QfSectionLabel(l10n.prayerPlaybackSection),
          const SizedBox(height: QurafySpacing.space1),
          _AdhanSettingsGroup(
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
              _ValueSettingRow(
                title: l10n.prayerMuezzinTitle,
                value: l10n.prayerMuezzinDefaultName,
                isLargeText: isLargeText,
              ),
              if (settings.enabled && state.needsExactAlarm)
                _ValueSettingRow(
                  title: l10n.prayerExactAlarmTitle,
                  subtitle: l10n.prayerExactAlarmSubtitle,
                  value: l10n.prayerAllowAction,
                  emphasizeValue: true,
                  isLargeText: isLargeText,
                  onTap: () => bloc.add(
                    AdhanExactAlarmPermissionRequested(language: language),
                  ),
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space2),
          Padding(
            padding: QurafySpacing.horizontal1,
            child: Text(
              l10n.prayerAttribution,
              style: typography.label.copyWith(
                fontWeight: FontWeight.w400,
                color: colors.muted,
              ),
            ),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: QurafySpacing.space6),
            _SectionHeader(
              title: l10n.prayerTestingSection,
              trailing: Text(
                l10n.prayerDebugOnlyLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: isLargeText ? TextAlign.start : TextAlign.end,
                style: typography.label.copyWith(
                  fontWeight: FontWeight.w400,
                  color: colors.muted,
                ),
              ),
              isLargeText: isLargeText,
            ),
            const SizedBox(height: QurafySpacing.space1),
            _AdhanSettingsGroup(
              children: [
                _ValueSettingRow(
                  title: l10n.prayerTestNotificationTitle,
                  subtitle: l10n.prayerTestNotificationSubtitle,
                  value: l10n.prayerTestAction,
                  emphasizeValue: true,
                  isLargeText: isLargeText,
                  onTap: () => bloc.add(AdhanTestScheduled(language: language)),
                ),
                _ValueSettingRow(
                  title: l10n.prayerTestPlayTitle,
                  value: l10n.prayerPlayAction,
                  emphasizeValue: true,
                  isLargeText: isLargeText,
                  onTap: () => bloc.add(const AdhanTestPlayRequested()),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Menampilkan pemilih mode suara (Adzan, Getar, Senyap) bergaya daftar sistem.
  void _showSoundModePicker(
    BuildContext context,
    AdhanBloc bloc,
    AdhanSettings settings,
    String language,
  ) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(QurafySpacing.space4),
        ),
        side: BorderSide(color: colors.edgeSoft, width: 1.0),
      ),
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
          ),
          child: Padding(
            padding: const EdgeInsets.only(bottom: QurafySpacing.space4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    QurafySpacing.space4,
                    QurafySpacing.space2,
                    QurafySpacing.space1,
                    QurafySpacing.space2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.prayerSoundModeSection,
                          style: typography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.commonClose,
                        constraints: const BoxConstraints(
                          minWidth: 48.0,
                          minHeight: 48.0,
                        ),
                        icon: Icon(
                          LucideIcons.x,
                          size: 18.0,
                          color: colors.muted,
                        ),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                ),
                Divider(color: colors.edgeSoft, height: 1.0, thickness: 1.0),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (
                          var index = 0;
                          index < PrayerSoundMode.values.length;
                          index++
                        ) ...[
                          if (index > 0)
                            Divider(
                              color: colors.edgeSoft,
                              height: 1.0,
                              thickness: 1.0,
                            ),
                          _SoundModePickerRow(
                            title: _modeLabel(
                              l10n,
                              PrayerSoundMode.values[index],
                            ),
                            description: _modeDescription(
                              l10n,
                              PrayerSoundMode.values[index],
                            ),
                            isSelected:
                                settings.mode == PrayerSoundMode.values[index],
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              bloc.add(
                                AdhanSettingsChanged(
                                  settings.copyWith(
                                    mode: PrayerSoundMode.values[index],
                                  ),
                                  language: language,
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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

  String? _resolveNotice(AppLocalizations l10n) {
    return switch (state.noticeType) {
      AdhanNoticeType.audioMissingOnLoad => l10n.prayerNoticeAudioMissingOnLoad,
      AdhanNoticeType.audioMissingOnPlay => l10n.prayerNoticeAudioMissingOnPlay,
      AdhanNoticeType.testScheduled => l10n.prayerNoticeTestScheduled,
      null => state.notice,
    };
  }
}

/// Tinggi minimum satu baris pengaturan agar selaras dengan `SettingsItem`.
const double _settingsRowMinHeight = 62.0;

/// Kepala seksi dengan label kiri dan keterangan kanan yang membagi lebar proporsional.
///
/// Memakai [QfSectionLabel] tanpa `trailing` bawaannya agar label kiri tidak
/// terpotong sepertiga lebar oleh `Spacer` pada layar sempit berskala besar.
/// Pada skala huruf besar, keterangan kanan diletakkan di bawah label.
class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget trailing;
  final bool isLargeText;

  const _SectionHeader({
    required this.title,
    required this.trailing,
    required this.isLargeText,
  });

  @override
  Widget build(BuildContext context) {
    if (isLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QfSectionLabel(title),
          const SizedBox(height: QurafySpacing.space1),
          trailing,
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTrailingWidth =
            ((constraints.maxWidth - QurafySpacing.space3) * 0.45).clamp(
              0.0,
              double.infinity,
            );

        return Row(
          children: [
            Expanded(child: QfSectionLabel(title)),
            const SizedBox(width: QurafySpacing.space3),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTrailingWidth),
              child: trailing,
            ),
          ],
        );
      },
    );
  }
}

/// Kelompok baris pengaturan dalam satu `QfSurfaceCard` standar Qurafy.
///
/// Memakai permukaan, radius, border `edgeSoft`, dan `qfCardShadow` bawaan
/// `QfSurfaceCard`, dengan garis pemisah 1px `edgeSoft` hanya di antara baris.
class _AdhanSettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _AdhanSettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfSurfaceCard(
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

/// Baris sakelar bergaya `SettingsItem` dengan target sentuh minimal 48dp.
class _SwitchSettingRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String semanticLabel;
  final bool value;
  final bool isEnabled;
  final ValueChanged<bool>? onChanged;

  const _SwitchSettingRow({
    required this.title,
    this.subtitle,
    required this.semanticLabel,
    required this.value,
    required this.isEnabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;

    return InkWell(
      excludeFromSemantics: true,
      onTap: onChanged != null ? () => onChanged!(!value) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _settingsRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: QurafySpacing.space3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w500,
                          color: isEnabled ? colors.ink : colors.muted,
                        ),
                      ),
                      if (hasSubtitle) ...[
                        const SizedBox(height: QurafySpacing.space1),
                        Text(
                          subtitle!,
                          style: typography.label.copyWith(
                            fontWeight: FontWeight.w400,
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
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

/// Baris pengaturan nilai/aksi: label di kiri, nilai di kanan, chevron bila interaktif.
///
/// Pada skala huruf besar, nilai dipindah ke bawah label agar tidak terpotong
/// di layar sempit.
class _ValueSettingRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String value;
  final bool emphasizeValue;
  final bool isLargeText;
  final VoidCallback? onTap;

  const _ValueSettingRow({
    required this.title,
    this.subtitle,
    required this.value,
    this.emphasizeValue = false,
    required this.isLargeText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final valueStyle = typography.label.copyWith(
      fontWeight: emphasizeValue ? FontWeight.w500 : FontWeight.w400,
      color: emphasizeValue ? colors.ink : colors.muted,
    );

    final trailingChromeWidth =
        QurafySpacing.space3 +
        (onTap != null ? QurafySpacing.space2 + 16.0 : 0.0);

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _settingsRowMinHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxValueWidth =
                ((constraints.maxWidth - trailingChromeWidth) * 0.56).clamp(
                  0.0,
                  double.infinity,
                );

            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colors.ink,
                        ),
                      ),
                      if (hasSubtitle) ...[
                        const SizedBox(height: QurafySpacing.space1),
                        Text(
                          subtitle!,
                          style: typography.label.copyWith(
                            fontWeight: FontWeight.w400,
                            color: colors.muted,
                          ),
                        ),
                      ],
                      if (isLargeText) ...[
                        const SizedBox(height: QurafySpacing.space1),
                        Text(value, style: valueStyle),
                      ],
                    ],
                  ),
                ),
                if (!isLargeText) ...[
                  const SizedBox(width: QurafySpacing.space3),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxValueWidth),
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: valueStyle,
                    ),
                  ),
                ],
                if (onTap != null) ...[
                  const SizedBox(width: QurafySpacing.space2),
                  ExcludeSemantics(
                    child: Icon(
                      LucideIcons.chevronRight,
                      size: 16.0,
                      color: colors.faint,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );

    if (onTap == null) {
      return content;
    }

    return InkWell(onTap: onTap, child: content);
  }
}

/// Satu opsi dalam pemilih mode suara dengan tanda centang aksen saat terpilih.
class _SoundModePickerRow extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _SoundModePickerRow({
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _settingsRowMinHeight),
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
                          fontWeight: FontWeight.w500,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space1),
                      Text(
                        description,
                        style: typography.label.copyWith(
                          fontWeight: FontWeight.w400,
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                if (isSelected)
                  ExcludeSemantics(
                    child: Icon(
                      LucideIcons.check,
                      size: 18.0,
                      color: colors.accent,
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

/// Catatan sekali tampil dalam kartu Qurafy standar dengan tombol tutup 48dp.
class _NoticeRow extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _NoticeRow({required this.message, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      liveRegion: true,
      child: QfSurfaceCard(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space2,
          QurafySpacing.space1,
          QurafySpacing.space2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                style: typography.label.copyWith(
                  fontWeight: FontWeight.w400,
                  color: colors.body,
                ),
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            IconButton(
              tooltip: context.l10n.commonClose,
              constraints: const BoxConstraints(
                minWidth: 48.0,
                minHeight: 48.0,
              ),
              icon: Icon(LucideIcons.x, size: 18.0, color: colors.muted),
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_segmented_tabs.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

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
          'Suara adzan',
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space2,
        QurafySpacing.space4,
        QurafySpacing.space8,
      ),
      children: [
        if (state.notice != null) ...[
          _NoticeCard(
            message: state.notice!,
            onDismiss: () => bloc.add(const AdhanNoticeDismissed()),
          ),
          const SizedBox(height: QurafySpacing.space4),
        ],
        _StatusCard(
          settings: settings,
          audioAvailable: state.audioAvailable,
          onEnabledChanged: (value) =>
              bloc.add(AdhanSettingsChanged(settings.copyWith(enabled: value))),
        ),
        if (settings.enabled) ...[
          const SizedBox(height: QurafySpacing.space6),
          const QfSectionLabel('Cara berbunyi'),
          const SizedBox(height: QurafySpacing.space2),
          QfSegmentedTabs(
            labels: const ['Adzan', 'Getar', 'Hening'],
            selectedIndex: settings.mode.index,
            height: 44.0,
            onChanged: (index) => bloc.add(
              AdhanSettingsChanged(
                settings.copyWith(mode: PrayerSoundMode.values[index]),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            _modeDescription(settings.mode),
            style: typography.caption.copyWith(
              fontSize: 12.5,
              height: 1.4,
              color: colors.muted,
            ),
          ),
        ],
        const SizedBox(height: QurafySpacing.space6),
        const QfSectionLabel('Waktu yang dinotifikasi'),
        const SizedBox(height: QurafySpacing.space2),
        Opacity(
          opacity: settings.enabled ? 1 : 0.5,
          child: _SectionCard(
            children: [
              PrayerAlarmToggles(
                settings: settings,
                onChanged: (next) => bloc.add(AdhanSettingsChanged(next)),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space6),
        const QfSectionLabel('Pemutaran'),
        const SizedBox(height: QurafySpacing.space2),
        _SectionCard(
          children: [
            QfSettingsTile(
              title: 'Adzan penuh saat aplikasi terbuka',
              subtitle: state.audioAvailable
                  ? 'Bisa dihentikan dari beranda'
                  : 'Berkas suara belum tersedia di build ini',
              trailing: Switch.adaptive(
                value: settings.playFullAdhanInApp && state.audioAvailable,
                onChanged: settings.enabled && state.audioAvailable
                    ? (value) => bloc.add(
                        AdhanSettingsChanged(
                          settings.copyWith(playFullAdhanInApp: value),
                        ),
                      )
                    : null,
              ),
            ),
            if (settings.enabled && state.needsExactAlarm)
              QfSettingsTile(
                title: 'Alarm tepat waktu',
                subtitle:
                    'Tanpa izin ini notifikasi bisa terlambat sampai '
                    'satu jam',
                trailing: QfButton(
                  label: 'Izinkan',
                  size: QfButtonSize.sm,
                  onPressed: () =>
                      bloc.add(const AdhanExactAlarmPermissionRequested()),
                ),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space4),
        Text(
          'Rekaman adzan: Nasser Al Qatami, Public Domain. Foto: Ayman dhū '
          'alghiná, CC BY-SA 4.0.',
          style: typography.caption.copyWith(
            fontSize: 11.5,
            color: colors.faint,
          ),
        ),
        if (kDebugMode) ...[
          const SizedBox(height: QurafySpacing.space6),
          const QfSectionLabel('Pengujian'),
          const SizedBox(height: QurafySpacing.space2),
          _SectionCard(
            children: [
              QfSettingsTile(
                title: 'Uji notifikasi',
                subtitle: 'Satu menit dari sekarang, mode adzan',
                trailing: QfButton(
                  label: 'Uji',
                  size: QfButtonSize.sm,
                  variant: QfButtonVariant.ghost,
                  onPressed: () => bloc.add(const AdhanTestScheduled()),
                ),
              ),
              QfSettingsTile(
                title: 'Putar adzan sekarang',
                subtitle: 'Menguji audio di dalam aplikasi',
                trailing: QfButton(
                  label: 'Putar',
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

  String _modeDescription(PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return 'Bunyi adzan saat waktu masuk. Di iPhone bunyinya 29 detik, '
            'lalu ketuk notifikasi untuk adzan penuh.';
      case PrayerSoundMode.vibrateOnly:
        return 'Getar tanpa bunyi saat waktu masuk.';
      case PrayerSoundMode.silent:
        return 'Pemberitahuan muncul tanpa bunyi dan tanpa getar.';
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
                  'Suara waktu sholat',
                  style: typography.body.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  enabled
                      ? '${_modeLabel(settings.mode)} · '
                            '${settings.activePrayers.length} waktu'
                      : 'Mati, tidak ada notifikasi',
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

  String _modeLabel(PrayerSoundMode mode) {
    switch (mode) {
      case PrayerSoundMode.adhan:
        return 'Adzan';
      case PrayerSoundMode.vibrateOnly:
        return 'Getar';
      case PrayerSoundMode.silent:
        return 'Hening';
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
            tooltip: 'Tutup',
            visualDensity: VisualDensity.compact,
            icon: Icon(LucideIcons.x, size: 15, color: colors.faint),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

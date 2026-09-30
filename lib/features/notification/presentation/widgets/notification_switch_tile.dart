import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';

/// Baris sakelar pada layar pemberitahuan.
class NotificationSwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const NotificationSwitchTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: QfSettingsTile(
        title: title,
        subtitle: subtitle,
        trailing: Switch.adaptive(
          value: value,
          activeTrackColor: colors.accent,
          onChanged: enabled ? onChanged : null,
        ),
      ),
    );
  }
}

/// Jam kirim dalam "HH:mm", dipakai saat pergeseran jam tenang belum diketahui.
String formatSendHour(int sendHour) {
  final hour = sendHour.clamp(0, 23).toString().padLeft(2, '0');
  return '$hour:00';
}

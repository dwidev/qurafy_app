import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/widgets/nav/qf_settings_tile.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengaturan',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: QurafySpacing.space1),
          Text(
            'Sesuaikan tema dan preferensi akun Anda.',
            style: typography.caption.copyWith(color: colors.muted),
          ),
          const SizedBox(height: QurafySpacing.space4),

          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: Column(
              children: [
                QfSettingsTile(
                  title: 'Ubah Tema',
                  subtitle: 'Ganti tema tampilan aplikasi',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ThemeSwatch(
                        paperColor: const Color(0xFFFFFFFF),
                        accentColor: const Color(0xFF16A34A),
                        // Since theme switcher was interactive before, we can just show a prompt/snackbar
                        isSelected:
                            context.theme.brightness == Brightness.light,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Ubah tema dapat dilakukan via Switcher.',
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: QurafySpacing.space2),
                      ThemeSwatch(
                        paperColor: const Color(0xFF0A0A0A),
                        accentColor: const Color(0xFF4ADE80),
                        isSelected: context.theme.brightness == Brightness.dark,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Ubah tema dapat dilakukan via Switcher.',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                QfSettingsTile(
                  title: 'Notifikasi Harian',
                  subtitle: 'Pengingat otomatis waktu tadabbur',
                  trailing: Icon(LucideIcons.chevronRight, color: colors.muted),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Fitur Pengingat segera hadir di Phase 2.',
                        ),
                      ),
                    );
                  },
                ),
                QfSettingsTile(
                  title: 'Keluar Akun',
                  subtitle: 'Logout dari akun Qurafy Anda',
                  trailing: Icon(LucideIcons.logOut, color: colors.muted),
                  onTap: () => context.go(AppRouter.loginPath),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ThemeSwatch extends StatelessWidget {
  final Color paperColor;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  const ThemeSwatch({
    super.key,
    required this.paperColor,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: paperColor,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected
                ? accentColor
                : Colors.grey.withValues(alpha: 0.3),
            width: isSelected ? 3 : 1,
          ),
        ),
        child: Center(
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../widgets/settings_widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _showTranslation = true;
  bool _showTransliteration = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: context.theme.brightness == Brightness.dark
          ? colors.paper
          : const Color(0xFFFAFAFA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space4,
            vertical: QurafySpacing.space4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Page Title
              Text(
                'Settings',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 28,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),

              // 2. Profile Card
              ProfileCard(
                name: 'Fahmi',
                email: 'fahmi@gmail.com',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Profil pengguna akan tersedia di Phase 2.',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),

              // 3. Preferensi Baca Group
              Text(
                'PREFERENSI BACA',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              SettingsGroup(
                children: [
                  SettingsItem(
                    icon: LucideIcons.moon,
                    title: 'Tema',
                    trailingText: 'Terang',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Ubah tema dapat disesuaikan via pengaturan sistem.',
                          ),
                        ),
                      );
                    },
                  ),
                  SettingsItem(
                    icon: LucideIcons.bookOpen,
                    title: 'Mode baca',
                    trailingText: 'Per ayat',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Ubah mode baca akan tersedia di Phase 2.',
                          ),
                        ),
                      );
                    },
                  ),
                  SettingsItem(
                    icon: LucideIcons.type,
                    title: 'Ukuran huruf Arab',
                    trailingText: 'Sedang',
                    bottomWidget: Padding(
                      padding: const EdgeInsets.only(left: 30.0),
                      child: Container(
                        height: 4,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: colors.edgeSoft,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: 0.5,
                          child: Container(
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Ukuran font Arab dapat disesuaikan di Phase 2.',
                          ),
                        ),
                      );
                    },
                  ),
                  SettingsItem(
                    icon: LucideIcons.languages,
                    title: 'Tampilkan terjemahan',
                    trailingWidget: Switch.adaptive(
                      value: _showTranslation,
                      onChanged: (val) {
                        setState(() {
                          _showTranslation = val;
                        });
                      },
                    ),
                  ),
                  SettingsItem(
                    icon: LucideIcons.type,
                    title: 'Tampilkan transliterasi',
                    trailingWidget: Switch.adaptive(
                      value: _showTransliteration,
                      onChanged: (val) {
                        setState(() {
                          _showTransliteration = val;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 4),

              // 4. Lainnya Group
              Text(
                'LAINNYA',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              SettingsGroup(
                children: [
                  SettingsItem(
                    icon: LucideIcons.shieldAlert,
                    title: 'Kebijakan Privasi',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Halaman Kebijakan Privasi akan terbuka di browser.',
                          ),
                        ),
                      );
                    },
                  ),
                  SettingsItem(
                    icon: LucideIcons.info,
                    title: 'Versi aplikasi',
                    trailingText: '1.0.0',
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space4 + 8),

              // 5. Logout Button
              LogoutButton(onTap: () => context.go(AppRouter.loginPath)),
            ],
          ),
        ),
      ),
    );
  }
}

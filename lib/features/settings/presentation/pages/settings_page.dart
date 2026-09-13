import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/constants/app_env.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/monitoring/alice_service.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/qf_loading_dialog.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';

import '../../domain/entities/user_settings.dart';
import '../widgets/settings_widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsPageView();
  }
}

class _SettingsPageView extends StatelessWidget {
  const _SettingsPageView();

  String _getFontLabel(String fontKey) {
    switch (fontKey) {
      case 'amiri':
        return 'Amiri Quran';
      case 'scheherazade':
        return 'Scheherazade New';
      case 'indopak':
        return 'IndoPak';
      case 'uthmanic':
      default:
        return 'Mushaf Madinah';
    }
  }

  String _getFontSizeLabel(double size) {
    if (size <= 30.0) return 'Kecil';
    if (size <= 38.0) return 'Sedang';
    if (size <= 46.0) return 'Besar';
    return 'Ekstra Besar';
  }

  void _showArabicFontPicker(
    BuildContext context,
    UserSettings currentSettings,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    final fonts = [
      {
        'key': 'uthmanic',
        'title': 'Mushaf Madinah',
        'subtitle': 'Standar Utsmani resmi Kompleks Raja Fahd',
      },
      {
        'key': 'amiri',
        'title': 'Amiri Quran',
        'subtitle': 'Khat Naskh klasik tebal & sangat jelas',
      },
      {
        'key': 'scheherazade',
        'title': 'Scheherazade New',
        'subtitle': 'Khat Naskh modern & bersih',
      },
      {
        'key': 'indopak',
        'title': 'IndoPak',
        'subtitle': 'Gaya tulisan Asia Selatan / Kemenag klasik',
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 32,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pilih Jenis Font Arab',
                    style: typography.heading.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pilih gaya kaligrafi teks Arab yang paling nyaman dibaca.',
                    style: typography.caption.copyWith(color: colors.muted),
                  ),
                  const SizedBox(height: 16),

                  // Live Preview Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.paper,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.edgeSoft),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                          style: QurafyTypography.getArabicTextStyle(
                            fontFamilyKey: currentSettings.arabicFontFamily,
                            fontSize: currentSettings.arabicFontSize,
                            color: colors.ink,
                          ),
                          textDirection: TextDirection.rtl,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 11,
                          ),
                          textAlign: TextAlign.left,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Options List
                  ...fonts.map((f) {
                    final isSelected =
                        currentSettings.arabicFontFamily == f['key'];
                    return InkWell(
                      onTap: () {
                        final updated = currentSettings.copyWith(
                          arabicFontFamily: f['key'],
                        );
                        context.read<SettingsBloc>().add(
                          UpdateSettingsEvent(updated),
                        );
                        Navigator.of(sheetContext).pop();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.accentSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? colors.accent : colors.edgeSoft,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    f['title']!,
                                    style: typography.body.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    f['subtitle']!,
                                    style: typography.caption.copyWith(
                                      color: colors.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: colors.accent,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showArabicFontSizePicker(
    BuildContext context,
    UserSettings currentSettings,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    final sizes = [
      {'label': 'Kecil', 'size': 28.0},
      {'label': 'Sedang (Standar)', 'size': 36.0},
      {'label': 'Besar', 'size': 44.0},
      {'label': 'Ekstra Besar', 'size': 52.0},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Ukuran Teks Arab',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),
              ...sizes.map((s) {
                final double sizeVal = s['size'] as double;
                final isSelected =
                    (currentSettings.arabicFontSize - sizeVal).abs() < 1.0;
                return InkWell(
                  onTap: () {
                    final updated = currentSettings.copyWith(
                      arabicFontSize: sizeVal,
                    );
                    context.read<SettingsBloc>().add(
                      UpdateSettingsEvent(updated),
                    );
                    Navigator.of(sheetContext).pop();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.accentSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? colors.accent : colors.edgeSoft,
                        width: isSelected ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s['label'] as String,
                          style: typography.body.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: colors.ink,
                          ),
                        ),
                        Text(
                          '${sizeVal.toInt()} px',
                          style: typography.caption.copyWith(
                            color: isSelected ? colors.accent : colors.muted,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  String _getThemeLabel(String theme) {
    switch (theme) {
      case 'light':
        return 'Terang';
      case 'dark':
        return 'Gelap';
      case 'system':
      default:
        return 'Sistem';
    }
  }

  void _showThemePicker(BuildContext context, UserSettings currentSettings) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    void updateTheme(String theme) {
      context.read<SettingsBloc>().add(
        UpdateSettingsEvent(currentSettings.copyWith(theme: theme)),
      );
    }

    if (isIOS) {
      showCupertinoModalPopup(
        context: context,
        builder: (dialogContext) => CupertinoActionSheet(
          title: const Text('Pilih Tema Tampilan'),
          message: const Text('Sesuaikan tema antarmuka aplikasi Qurafy.'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                updateTheme('light');
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Terang (Light)'),
                  if (currentSettings.theme == 'light') ...[
                    const SizedBox(width: 8),
                    const Icon(CupertinoIcons.checkmark_alt, size: 18),
                  ],
                ],
              ),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                updateTheme('dark');
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Gelap (Dark)'),
                  if (currentSettings.theme == 'dark') ...[
                    const SizedBox(width: 8),
                    const Icon(CupertinoIcons.checkmark_alt, size: 18),
                  ],
                ],
              ),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                updateTheme('system');
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Mengikuti Sistem (System)'),
                  if (currentSettings.theme == 'system') ...[
                    const SizedBox(width: 8),
                    const Icon(CupertinoIcons.checkmark_alt, size: 18),
                  ],
                ],
              ),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
        ),
      );
      return;
    }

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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Pilih Tema Tampilan',
                style: typography.body.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 16.0,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 16),
              _buildThemeModalTile(
                title: 'Terang (Light)',
                isSelected: currentSettings.theme == 'light',
                onTap: () {
                  Navigator.pop(sheetContext);
                  updateTheme('light');
                },
                colors: colors,
                typography: typography,
              ),
              const SizedBox(height: 8),
              _buildThemeModalTile(
                title: 'Gelap (Dark)',
                isSelected: currentSettings.theme == 'dark',
                onTap: () {
                  Navigator.pop(sheetContext);
                  updateTheme('dark');
                },
                colors: colors,
                typography: typography,
              ),
              const SizedBox(height: 8),
              _buildThemeModalTile(
                title: 'Mengikuti Sistem (System)',
                isSelected: currentSettings.theme == 'system',
                onTap: () {
                  Navigator.pop(sheetContext);
                  updateTheme('system');
                },
                colors: colors,
                typography: typography,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeModalTile({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
    required dynamic colors,
    required dynamic typography,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: isSelected ? colors.edgeSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.edge : colors.edgeSoft,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 14.0,
              ),
            ),
            if (isSelected)
              Icon(LucideIcons.check, color: colors.accent, size: 18),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    if (isIOS) {
      showCupertinoModalPopup(
        context: context,
        builder: (dialogContext) => CupertinoActionSheet(
          title: const Text('Keluar dari Akun'),
          message: const Text('Apakah kamu yakin ingin keluar dari Qurafy?'),
          actions: [
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.read<AuthBloc>().add(const AuthLogoutRequested());
              },
              child: const Text('Keluar'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edgeSoft, width: 1),
        ),
        title: Text(
          'Keluar dari Akun',
          style: typography.body.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 18.0,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Apakah kamu yakin ingin keluar dari Qurafy?',
          style: typography.caption.copyWith(
            color: colors.body,
            fontSize: 14.0,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Batal',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<AuthBloc>().add(const AuthLogoutRequested());
            },
            child: Text(
              'Keluar',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthLoading) {
          QfLoadingDialog.show(context);
        } else {
          QfLoadingDialog.hide(context);
        }

        if (state is Unauthenticated) {
          context.go(AppRouter.loginPath);
        }
      },
      builder: (context, authState) {
        final userName = (authState is Authenticated)
            ? authState.user.name
            : 'Pengguna Qurafy';
        final userEmail = (authState is Authenticated)
            ? authState.user.email
            : 'Belum masuk';

        return BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, settingsState) {
            final showTranslation = (settingsState is SettingsLoaded)
                ? settingsState.settings.showTranslation
                : true;
            final showTransliteration = (settingsState is SettingsLoaded)
                ? settingsState.settings.showTransliteration
                : false;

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

                      // 2. Profile Card (Dynamic from AuthBloc)
                      ProfileCard(
                        name: userName,
                        email: userEmail,
                        onTap: () {},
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
                            trailingText: (settingsState is SettingsLoaded)
                                ? _getThemeLabel(settingsState.settings.theme)
                                : 'Sistem',
                            onTap: () {
                              if (settingsState is SettingsLoaded) {
                                _showThemePicker(
                                  context,
                                  settingsState.settings,
                                );
                              }
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.bookOpen,
                            title: 'Mode bacaan default',
                            trailingText: 'Per Ayat',
                          ),
                          SettingsItem(
                            icon: LucideIcons.penTool,
                            title: 'Jenis font Arab',
                            trailingText: (settingsState is SettingsLoaded)
                                ? _getFontLabel(
                                    settingsState.settings.arabicFontFamily,
                                  )
                                : 'Mushaf Madinah',
                            onTap: () {
                              if (settingsState is SettingsLoaded) {
                                _showArabicFontPicker(
                                  context,
                                  settingsState.settings,
                                );
                              }
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.type,
                            title: 'Ukuran font Arab',
                            trailingText: (settingsState is SettingsLoaded)
                                ? _getFontSizeLabel(
                                    settingsState.settings.arabicFontSize,
                                  )
                                : 'Sedang',
                            onTap: () {
                              if (settingsState is SettingsLoaded) {
                                _showArabicFontSizePicker(
                                  context,
                                  settingsState.settings,
                                );
                              }
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.languages,
                            title: 'Tampilkan terjemahan',
                            trailingWidget: Switch.adaptive(
                              value: showTranslation,
                              onChanged: (val) {
                                if (settingsState is SettingsLoaded) {
                                  context.read<SettingsBloc>().add(
                                    UpdateSettingsEvent(
                                      settingsState.settings.copyWith(
                                        showTranslation: val,
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                          SettingsItem(
                            icon: LucideIcons.type,
                            title: 'Tampilkan transliterasi',
                            trailingWidget: Switch.adaptive(
                              value: showTransliteration,
                              onChanged: (val) {
                                if (settingsState is SettingsLoaded) {
                                  context.read<SettingsBloc>().add(
                                    UpdateSettingsEvent(
                                      settingsState.settings.copyWith(
                                        showTransliteration: val,
                                      ),
                                    ),
                                  );
                                }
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
                            trailingText:
                                '1.0.0 (${AppEnv.environment.name.toUpperCase()})',
                          ),
                        ],
                      ),

                      // 5. Developer / Inspector Group (Khusus UAT & Local Dev)
                      if (!AppEnv.isProd) ...[
                        const SizedBox(height: QurafySpacing.space4 + 4),
                        Text(
                          'DEVELOPER & MONITORING',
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
                              icon: LucideIcons.bug,
                              title: 'Alice HTTP Inspector',
                              trailingText: 'Buka Log',
                              onTap: () {
                                if (getIt.isRegistered<AliceService>()) {
                                  getIt<AliceService>().showInspector();
                                }
                              },
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: QurafySpacing.space4 + 8),

                      // 6. Logout Button
                      LogoutButton(onTap: () => _showLogoutDialog(context)),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

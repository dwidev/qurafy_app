import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_env.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/cubit/entitlement_state.dart';
import '../../domain/entities/user_settings.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';
import '../widgets/reader_preferences_constants.dart';
import '../widgets/settings_widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsPageView();
  }
}

class _SettingsPageView extends StatefulWidget {
  const _SettingsPageView();

  @override
  State<_SettingsPageView> createState() => _SettingsPageViewState();
}

class _SettingsPageViewState extends State<_SettingsPageView> {
  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthBloc>().state;
    if (authState is! Authenticated && authState is! AuthLoading) {
      context.read<AuthBloc>().add(const AuthCheckRequested());
    }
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Pilih Tema Tampilan',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 18,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.muted),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Terang (Light)'),
                trailing: currentSettings.theme == 'light'
                    ? Icon(Icons.check_circle, color: colors.accent)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  updateTheme('light');
                },
              ),
              ListTile(
                title: const Text('Gelap (Dark)'),
                trailing: currentSettings.theme == 'dark'
                    ? Icon(Icons.check_circle, color: colors.accent)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  updateTheme('dark');
                },
              ),
              ListTile(
                title: const Text('Mengikuti Sistem (System)'),
                trailing: currentSettings.theme == 'system'
                    ? Icon(Icons.check_circle, color: colors.accent)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  updateTheme('system');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: 'Keluar dari Akun',
      message: 'Apakah Anda yakin ingin keluar? Anda perlu login kembali untuk mengakses target khatam Anda.',
      confirmLabel: 'Keluar',
      cancelLabel: 'Batal',
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      QfLoadingDialog.show(context);
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Unauthenticated) {
          QfLoadingDialog.hide(context);
          context.go(AppRouter.loginPath);
        }
      },
      builder: (context, authState) {
        final userName =
            (authState is Authenticated && authState.user.name.isNotEmpty)
            ? authState.user.name
            : 'Pengguna Qurafy';
        final userEmail =
            (authState is Authenticated && authState.user.email.isNotEmpty)
            ? authState.user.email
            : 'Belum masuk';

        return BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, settingsState) {
            final settings = settingsState is SettingsLoaded
                ? settingsState.settings
                : const UserSettings();

            final currentFontTitle = ReaderPreferencesConstants.getFontTitle(
              settings.arabicFontFamily,
            );
            final currentFontSize = settings.arabicFontSize.toInt();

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
                        'Pengaturan',
                        style: typography.heading.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 28,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space4),

                      // 2. Profile Card
                      ProfileCard(
                        name: userName,
                        email: userEmail,
                        onTap: () {},
                      ),
                      const SizedBox(height: QurafySpacing.space4),

                      // 2b. Qurafy Pro — kebijakan: penempatan natural, bukan
                      // pop-up. Satu tile di Settings sudah cukup.
                      BlocBuilder<EntitlementCubit, EntitlementState>(
                        builder: (context, entState) {
                          final isPro =
                              entState is EntitlementLoaded &&
                              entState.entitlement.isPro;

                          return _ProEntryCard(
                            isPro: isPro,
                            onTap: () {
                              context.push(AppRouter.subscriptionPlansPath);
                            },
                          );
                        },
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 3. Aktivitas & Pengingat
                      Text(
                        'AKTIVITAS & SIMPANAN',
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
                            icon: LucideIcons.bookmark,
                            title: 'Tersimpan & Favorit',
                            trailingText: 'Lihat Ayat',
                            onTap: () {
                              context.push(AppRouter.bookmarksPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.barChart2,
                            title: 'Statistik & Analisis',
                            trailingText: 'Lihat Detail',
                            onTap: () {
                              context.push(AppRouter.analyticsPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.bell,
                            title: 'Pemberitahuan & Pengingat',
                            trailingText: 'Atur Jadwal',
                            onTap: () {
                              context.push(AppRouter.reminderSettingsPath);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 4. Preferensi Baca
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
                            icon: LucideIcons.slidersHorizontal,
                            title: 'Preferensi Bacaan',
                            trailingText:
                                '$currentFontTitle · ${currentFontSize}pt',
                            onTap: () {
                              context.push(AppRouter.readerPreferencesPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.moon,
                            title: 'Tema',
                            trailingText: _getThemeLabel(settings.theme),
                            onTap: () {
                              _showThemePicker(context, settings);
                            },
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

class _ProEntryCard extends StatelessWidget {
  final bool isPro;
  final VoidCallback onTap;

  const _ProEntryCard({required this.isPro, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.all(QurafySpacing.space3 + 2),
      child: Row(
        children: [
          Container(
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.crown, size: 20.0, color: colors.accent),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Upgrade ke Pro',
                      style: typo.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: colors.ink,
                      ),
                    ),
                    if (isPro) ...[
                      const SizedBox(width: 6.0),
                      const QfProBadge(size: 11.0),
                    ],
                  ],
                ),
                const SizedBox(height: 2.0),
                Text(
                  isPro
                      ? 'Paket Qurafy Pro aktif'
                      : 'Buka analitik & jeda tanpa kuota',
                  style: typo.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 8.0,
              ),
              decoration: BoxDecoration(
                color: colors.ink,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
              child: Text(
                isPro ? 'Detail' : 'Lihat Paket',
                style: typo.label.copyWith(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: colors.paper,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../legal/presentation/pages/legal_page.dart';
import '../../../milestone/presentation/widgets/milestone_preview_host.dart';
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
        // Foto profil dari `/auth` (§1.1). `null` sah — kartu menampilkan
        // inisial selama pengguna belum punya foto.
        final userPhoto = authState is Authenticated
            ? authState.user.image
            : null;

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
              // Latar memakai token `paper`, bukan hex `#FAFAFA` yang ditulis
              // langsung: nilai itu tidak ikut berubah bersama tema (dan di dark
              // mode hanya ditambal lewat percabangan `brightness`). `paper`
              // sudah benar untuk kedua tema tanpa cabang.
              backgroundColor: colors.paper,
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
                      // Judul layar memakai skala `heading` apa adanya (20sp),
                      // bukan 28sp bold: bobot hanya w500 dan penekanan datang
                      // dari warna `ink` serta ruang kosong di sekitarnya.
                      Text(
                        'Pengaturan',
                        style: typography.heading.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colors.ink,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space4),

                      // 2. Profile Card (termasuk baris Qurafy Pro — satu
                      // kartu utuh, bukan dua tile terpisah).
                      BlocBuilder<EntitlementCubit, EntitlementState>(
                        builder: (context, entState) {
                          return ProfileCard(
                            name: userName,
                            email: userEmail,
                            photo: userPhoto,
                            isPro: entState.isPro,
                            onUpgradeTap: () {
                              context.push(
                                entState.isPro
                                    ? AppRouter.manageSubscriptionPath
                                    : AppRouter.subscriptionPlansPath,
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      MilestonePreviewHost(
                        onSeeAll: () {
                          context.push(AppRouter.milestonesPath);
                        },
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 3. Aktivitas & Pengingat
                      // Label seksi memakai `QfSectionLabel` — satu bentuk untuk
                      // seluruh app (sentence case, `muted`, w500, 13px).
                      const QfSectionLabel('Aktivitas'),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.barChart2,
                            title: 'Statistik & Analisis',
                            onTap: () {
                              context.push(AppRouter.analyticsPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.calendarDays,
                            title: 'Kalender Journey',
                            onTap: () {
                              context.push(AppRouter.journeyCalendarPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.bell,
                            title: 'Pemberitahuan & Pengingat',
                            onTap: () {
                              context.push(AppRouter.notificationSettingsPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.volume2,
                            title: 'Suara adzan',
                            onTap: () {
                              context.push(AppRouter.adhanSettingsPath);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 4. Preferensi Baca
                      const QfSectionLabel('Preferensi Baca'),
                      const SizedBox(height: QurafySpacing.space1),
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

                      // 5. Alat Bantu
                      const QfSectionLabel('Alat Bantu'),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.compass,
                            title: 'Arah Kiblat',
                            onTap: () {
                              context.push(AppRouter.qiblaPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.calculator,
                            title: 'Kalkulator Zakat',
                            onTap: () {
                              context.push(AppRouter.zakatCalculatorPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.circleDot,
                            title: 'Tasbih digital',
                            onTap: () {
                              context.push(AppRouter.zikirCounterPath);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 6. Lainnya Group
                      const QfSectionLabel('Lainnya'),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.creditCard,
                            title: 'Kelola Langganan',
                            onTap: () {
                              context.push(AppRouter.manageSubscriptionPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.shieldAlert,
                            title: 'Kebijakan Privasi',
                            onTap: () {
                              context.push(LegalPage.privacyPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.fileText,
                            title: 'Syarat & Ketentuan',
                            onTap: () {
                              context.push(LegalPage.termsPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.info,
                            title: 'Versi aplikasi',
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4.0),
                      const QfSectionLabel('Dukungan'),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.heartHandshake,
                            title: 'Dukung Qurafy',
                            onTap: () {
                              context.push(AppRouter.supportQurafyPath);
                            },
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

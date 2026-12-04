import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/localization/locale_cubit.dart';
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
import '../widgets/language_picker.dart';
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

  String _getThemeLabel(BuildContext context, String theme) {
    final l10n = context.l10n;
    switch (theme) {
      case 'light':
        return l10n.settingsThemeLight;
      case 'dark':
        return l10n.settingsThemeDark;
      case 'system':
      default:
        return l10n.settingsThemeSystem;
    }
  }

  void _showThemePicker(BuildContext context, UserSettings currentSettings) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    final l10n = context.l10n;

    void updateTheme(String theme) {
      context.read<SettingsBloc>().add(
        UpdateSettingsEvent(currentSettings.copyWith(theme: theme)),
      );
    }

    if (isIOS) {
      showCupertinoModalPopup(
        context: context,
        builder: (dialogContext) => CupertinoActionSheet(
          title: Text(l10n.settingsThemePickerTitle),
          message: Text(l10n.settingsThemePickerMessage),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                updateTheme('light');
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(l10n.settingsThemeOptionLight),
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
                  Text(l10n.settingsThemeOptionDark),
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
                  Text(l10n.settingsThemeOptionSystem),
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
            child: Text(l10n.commonCancel),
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
                    l10n.settingsThemePickerTitle,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 18.0,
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
                title: Text(l10n.settingsThemeOptionLight),
                trailing: currentSettings.theme == 'light'
                    ? Icon(Icons.check_circle, color: colors.accent)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  updateTheme('light');
                },
              ),
              ListTile(
                title: Text(l10n.settingsThemeOptionDark),
                trailing: currentSettings.theme == 'dark'
                    ? Icon(Icons.check_circle, color: colors.accent)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  updateTheme('dark');
                },
              ),
              ListTile(
                title: Text(l10n.settingsThemeOptionSystem),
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
    final l10n = context.l10n;
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: l10n.settingsLogoutTitle,
      message: l10n.settingsLogoutMessage,
      confirmLabel: l10n.settingsLogoutConfirm,
      cancelLabel: l10n.commonCancel,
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
    final l10n = context.l10n;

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
            : l10n.settingsGuestName;
        final userEmail =
            (authState is Authenticated && authState.user.email.isNotEmpty)
            ? authState.user.email
            : l10n.settingsGuestEmail;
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
                        l10n.settingsTitle,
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
                      QfSectionLabel(l10n.settingsSectionActivity),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.barChart2,
                            title: l10n.settingsAnalytics,
                            onTap: () {
                              context.push(AppRouter.analyticsPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.calendarDays,
                            title: l10n.settingsJourneyCalendar,
                            onTap: () {
                              context.push(AppRouter.journeyCalendarPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.bell,
                            title: l10n.settingsNotifications,
                            onTap: () {
                              context.push(AppRouter.notificationSettingsPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.volume2,
                            title: l10n.settingsAdhanSound,
                            onTap: () {
                              context.push(AppRouter.adhanSettingsPath);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 4. Preferensi Baca
                      QfSectionLabel(l10n.settingsSectionReading),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.slidersHorizontal,
                            title: l10n.settingsReaderPreferences,
                            trailingText:
                                '$currentFontTitle · ${currentFontSize}pt',
                            onTap: () {
                              context.push(AppRouter.readerPreferencesPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.moon,
                            title: l10n.settingsTheme,
                            trailingText: _getThemeLabel(
                              context,
                              settings.theme,
                            ),
                            onTap: () {
                              _showThemePicker(context, settings);
                            },
                          ),
                          BlocBuilder<LocaleCubit, AppLanguage>(
                            builder: (context, language) => SettingsItem(
                              icon: LucideIcons.languages,
                              title: l10n.settingsLanguage,
                              trailingText: language.nativeName,
                              onTap: () => showLanguagePicker(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 5. Alat Bantu
                      QfSectionLabel(l10n.settingsSectionTools),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.compass,
                            title: l10n.settingsQibla,
                            onTap: () {
                              context.push(AppRouter.qiblaPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.sparkles,
                            title: l10n.homeShortcutInspiration,
                            onTap: () {
                              context.push(AppRouter.inspirationPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.calculator,
                            title: l10n.settingsZakat,
                            onTap: () {
                              context.push(AppRouter.zakatCalculatorPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.circleDot,
                            title: l10n.settingsTasbih,
                            onTap: () {
                              context.push(AppRouter.zikirCounterPath);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 6. Lainnya Group
                      QfSectionLabel(l10n.settingsSectionOther),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.creditCard,
                            title: l10n.settingsManageSubscription,
                            onTap: () {
                              context.push(AppRouter.manageSubscriptionPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.shieldAlert,
                            title: l10n.settingsPrivacyPolicy,
                            onTap: () {
                              context.push(LegalPage.privacyPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.fileText,
                            title: l10n.settingsTerms,
                            onTap: () {
                              context.push(LegalPage.termsPath);
                            },
                          ),
                          SettingsItem(
                            icon: LucideIcons.info,
                            title: l10n.settingsAppVersion,
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4.0),
                      QfSectionLabel(l10n.settingsSectionSupport),
                      const SizedBox(height: QurafySpacing.space1),
                      SettingsGroup(
                        children: [
                          SettingsItem(
                            icon: LucideIcons.heartHandshake,
                            title: l10n.settingsSupportQurafy,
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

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

import '../widgets/settings_widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _showTranslation = true;
  bool _showTransliteration = false;

  void _showLogoutDialog(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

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
            fontSize: 18,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Apakah kamu yakin ingin keluar dari Qurafy?',
          style: typography.caption.copyWith(color: colors.body, fontSize: 14),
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
        } else if (state is AuthFailureState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: colors.ink),
          );
        }
      },
      builder: (context, state) {
        final userName = (state is Authenticated)
            ? state.user.name
            : 'Pengguna Qurafy';
        final userEmail = (state is Authenticated)
            ? state.user.email
            : 'Belum masuk';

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
                  ProfileCard(name: userName, email: userEmail, onTap: () {}),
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
                                'Ubah mode baca akan tersedia di pengaturan reader.',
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
                                'Ukuran font Arab dapat disesuaikan di reader.',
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
  }
}

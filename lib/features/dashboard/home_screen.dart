import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/avatar/qf_avatar.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';

class HomeScreen extends StatelessWidget {
  static const Key ramadanNavActiveAccentKey = ValueKey(
    'ramadan_nav_active_accent',
  );

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final Widget child;

  const HomeScreen({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final isRamadan = RamadanThemeMarker.isActiveIn(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topBorderColor = isRamadan
        ? RamadanOrnamentPalette.of(context).goldBorder
              .withValues(alpha: isDark ? 0.30 : 0.42)
        : colors.edgeSoft;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: topBorderColor, width: 1.0)),
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTabSelected,
          backgroundColor: colors.surface,
          selectedItemColor: colors.ink,
          unselectedItemColor: colors.faint,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          selectedLabelStyle: typography.caption.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 10.0,
          ),
          unselectedLabelStyle: typography.caption.copyWith(fontSize: 10.0),
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(
              icon: _RamadanNavIcon(
                showAccent: isRamadan && currentIndex == 0,
                child: Icon(
                  currentIndex == 0 ? LucideIcons.home : LucideIcons.home,
                ),
              ),
              label: l10n.navHome,
            ),
            BottomNavigationBarItem(
              icon: _RamadanNavIcon(
                showAccent: isRamadan && currentIndex == 1,
                child: Icon(
                  currentIndex == 1
                      ? LucideIcons.bookOpen
                      : LucideIcons.bookOpen,
                ),
              ),
              label: l10n.navRead,
            ),
            BottomNavigationBarItem(
              icon: _RamadanNavIcon(
                showAccent: isRamadan && currentIndex == 2,
                child: Icon(
                  currentIndex == 2 ? LucideIcons.target : LucideIcons.target,
                ),
              ),
              label: l10n.navPlan,
            ),
            BottomNavigationBarItem(
              icon: _RamadanNavIcon(
                showAccent: isRamadan && currentIndex == 3,
                child: Icon(
                  currentIndex == 3
                      ? LucideIcons.usersRound
                      : LucideIcons.users,
                ),
              ),
              label: l10n.navGroup,
            ),
            BottomNavigationBarItem(
              icon: _RamadanNavIcon(
                showAccent: isRamadan && currentIndex == 4,
                child: _NavbarAvatar(isSelected: currentIndex == 4),
              ),
              label: l10n.navAccount,
            ),
          ],
        ),
      ),
    );
  }
}

/// Membungkus ikon tab navigasi dengan satu [RamadanBrandMark] minimal
/// di sudut kanan atas ketika tema Ramadan aktif dan tab sedang dipilih.
class _RamadanNavIcon extends StatelessWidget {
  final bool showAccent;
  final Widget child;

  const _RamadanNavIcon({required this.showAccent, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!showAccent) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        const Positioned(
          top: -3.0,
          right: -6.0,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RamadanBrandMark(
                key: HomeScreen.ramadanNavActiveAccentKey,
                size: 9.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Avatar bulat profil di navbar dengan fallback inisial nama.
class _NavbarAvatar extends StatelessWidget {
  final bool isSelected;

  const _NavbarAvatar({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    User? user;
    try {
      final authState = context.watch<AuthBloc>().state;
      if (authState is Authenticated) {
        user = authState.user;
      }
    } catch (_) {}

    final photo = user?.image?.trim();
    final name = user?.name.trim() ?? '';
    final initial = name.isNotEmpty
        ? name.characters.first.toUpperCase()
        : (user?.email.isNotEmpty == true
              ? user!.email.characters.first.toUpperCase()
              : 'U');

    const double outerSize = 24.0;
    const double borderWidth = 1.5;
    // Ring + padding tetap di sini; isi bulatan (foto/inisial) milik QfAvatar.
    final innerSize = outerSize - (isSelected ? 2 * 1.5 : 0.0);

    return Container(
      width: outerSize,
      height: outerSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? colors.ink : colors.edgeSoft,
          width: isSelected ? borderWidth : 1.0,
        ),
      ),
      padding: EdgeInsets.all(isSelected ? 1.5 : 0.0),
      child: ClipOval(
        child: QfAvatar(
          source: AvatarSource.from(photo),
          initials: initial,
          size: innerSize,
          backgroundColor: isSelected ? colors.ink : colors.edgeSoft,
          initialsStyle: typography.label.copyWith(
            color: isSelected ? colors.paper : colors.muted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}

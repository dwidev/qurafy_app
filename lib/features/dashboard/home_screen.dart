import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';

class HomeScreen extends StatelessWidget {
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

    return Scaffold(
      backgroundColor: colors.paper,
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.edgeSoft, width: 1.0)),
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
              icon: Icon(
                currentIndex == 0 ? LucideIcons.home : LucideIcons.home,
              ),
              label: l10n.navHome,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                currentIndex == 1 ? LucideIcons.bookOpen : LucideIcons.bookOpen,
              ),
              label: l10n.navRead,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                currentIndex == 2 ? LucideIcons.target : LucideIcons.target,
              ),
              label: l10n.navPlan,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                currentIndex == 3 ? LucideIcons.usersRound : LucideIcons.users,
              ),
              label: l10n.navGroup,
            ),
            BottomNavigationBarItem(
              icon: _NavbarAvatar(isSelected: currentIndex == 4),
              label: l10n.navAccount,
            ),
          ],
        ),
      ),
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

    Widget buildInitialFallback() {
      return Container(
        color: isSelected ? colors.ink : colors.edgeSoft,
        alignment: Alignment.center,
        child: Text(
          initial,
          style: typography.label.copyWith(
            color: isSelected ? colors.paper : colors.muted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
      );
    }

    final hasPhoto = photo != null && photo.isNotEmpty;
    // Decode di ukuran tampil × DPR (inner ≤ `outerSize`), bukan aslinya.
    final cacheSize = (outerSize * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1200);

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
        child: hasPhoto
            ? (photo.startsWith('http')
                  ? Image(
                      image: ResizeImage(
                        NetworkImage(photo),
                        width: cacheSize,
                        height: cacheSize,
                        policy: ResizeImagePolicy.fit,
                      ),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (_, _, _) => buildInitialFallback(),
                    )
                  : Image.asset(
                      photo,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (_, _, _) => buildInitialFallback(),
                    ))
            : buildInitialFallback(),
      ),
    );
  }
}

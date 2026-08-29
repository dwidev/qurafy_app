import 'package:flutter/material.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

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
    final isDark = context.theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? colors.paper : const Color(0xFFFAFAFA),
      body: SafeArea(child: child),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.edgeSoft, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onTabSelected,
          backgroundColor: colors.surface,
          selectedItemColor: isDark ? Colors.white : Colors.black,
          unselectedItemColor: colors.faint,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          selectedLabelStyle: typography.caption.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
          unselectedLabelStyle: typography.caption.copyWith(fontSize: 10),
          type: BottomNavigationBarType.fixed,
          items: [
            BottomNavigationBarItem(
              icon: Icon(
                currentIndex == 0 ? LucideIcons.home : LucideIcons.home,
              ),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                currentIndex == 1 ? LucideIcons.book : LucideIcons.book,
              ),
              label: 'Plan',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                currentIndex == 2
                    ? LucideIcons.barChart2
                    : LucideIcons.barChart2,
              ),
              label: 'Progress',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                currentIndex == 3 ? LucideIcons.settings : LucideIcons.settings,
              ),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

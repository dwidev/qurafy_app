import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../widgets/quick_reading_card.dart';
import '../widgets/khatam_analytics_card.dart';
import '../widgets/inspiration_card.dart';
import '../widgets/prayer_widget.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final endColor = isDark ? colors.paper : const Color(0xFFFAFAFA);

    return Scaffold(
      backgroundColor: endColor,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PrayerWidget(),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: QurafySpacing.space4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QuickReadingCard(
                    onTap: () => context.push(AppRouter.readerPath),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  KhatamAnalyticsCard(
                    onTap: () => context.go(AppRouter.planPath),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  const InspirationCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

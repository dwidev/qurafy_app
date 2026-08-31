import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_active_plan.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/create_plan_sheet.dart';

import 'package:qurafy_app/features/read/presentation/widgets/focus_mode_sheet.dart';

import '../widgets/quick_reading_card.dart';
import '../widgets/khatam_analytics_card.dart';
import '../widgets/inspiration_card.dart';
import '../widgets/prayer_widget.dart';
import '../widgets/home_empty_state.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final endColor = isDark ? colors.paper : const Color(0xFFFAFAFA);

    return Scaffold(
      backgroundColor: endColor,
      body: ValueListenableBuilder<KhatamPlan?>(
        valueListenable: GetActivePlan.instance,
        builder: (context, activePlan, child) {
          final hasActivePlan = activePlan != null;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PrayerWidget(showGreeting: hasActivePlan),
                if (hasActivePlan)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space4,
                      vertical: QurafySpacing.space4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QuickReadingCard(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (sheetContext) => FocusModeSheet(
                                onStart: (isPhysical, isFocusMode) {
                                  if (isPhysical) {
                                    context.push(
                                      '${AppRouter.physicalTimerPath}?focus=' +
                                          isFocusMode.toString(),
                                    );
                                  } else {
                                    context.push(
                                      '${AppRouter.readerPath}?mode=khatam&focus=' +
                                          isFocusMode.toString(),
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: QurafySpacing.space4),
                        KhatamAnalyticsCard(
                          onTap: () => context.go(AppRouter.planPath),
                        ),
                        const SizedBox(height: QurafySpacing.space4),
                        const InspirationCard(),
                      ],
                    ),
                  )
                else
                  HomeEmptyState(
                    onCreatePlanPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => const CreatePlanSheet(),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

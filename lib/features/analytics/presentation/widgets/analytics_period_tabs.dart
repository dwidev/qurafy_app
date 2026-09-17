import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';

enum AnalyticsPeriod { week, month, allTime }

class AnalyticsPeriodTabs extends StatelessWidget {
  final AnalyticsPeriod selectedPeriod;
  final ValueChanged<AnalyticsPeriod> onPeriodChanged;

  const AnalyticsPeriodTabs({
    super.key,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Row(
        children: [
          _buildTab(
            title: 'Minggu Ini',
            period: AnalyticsPeriod.week,
            colors: colors,
            typography: typography,
          ),
          _buildTab(
            title: 'Bulan Ini',
            period: AnalyticsPeriod.month,
            colors: colors,
            typography: typography,
          ),
          _buildTab(
            title: 'Sepanjang Waktu',
            period: AnalyticsPeriod.allTime,
            colors: colors,
            typography: typography,
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required String title,
    required AnalyticsPeriod period,
    required dynamic colors,
    required dynamic typography,
  }) {
    final isSelected = selectedPeriod == period;

    return Expanded(
      child: GestureDetector(
        onTap: () => onPeriodChanged(period),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              title,
              style: typography.caption.copyWith(
                color: isSelected ? colors.paper : colors.muted,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

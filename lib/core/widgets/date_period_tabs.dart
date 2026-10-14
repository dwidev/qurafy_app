import 'package:flutter/material.dart';

import '../design_system/spacing.dart';
import '../extensions/context_extension.dart';

/// Periode tanggal yang dipilih pada pemilih rentang waktu (mingguan / bulanan /
/// tahunan / semua).
enum DatePeriod { week, month, yearly, allTime }

/// Pemilih periode tanggal reusable: kapsul dengan segmen "Mingguan / Bulanan /
/// Tahunan / Semua", indikator meluncur halus mengikuti pilihan aktif.
///
/// Tidak terikat fitur apa pun — dipakai oleh layar analitik personal maupun
/// grup untuk mengganti granularitas rentang waktu.
class DatePeriodTabs extends StatelessWidget {
  final DatePeriod selectedPeriod;
  final ValueChanged<DatePeriod> onPeriodChanged;

  const DatePeriodTabs({
    super.key,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });

  static const _labels = ['Mingguan', 'Bulanan', 'Tahunan', 'Semua'];
  static const _periods = [
    DatePeriod.week,
    DatePeriod.month,
    DatePeriod.yearly,
    DatePeriod.allTime,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final currentIndex = _periods.indexOf(selectedPeriod);

    return Container(
      height: 38.0,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / _labels.length;
          final alignX = _labels.length == 1
              ? 0.0
              : (currentIndex / (_labels.length - 1)) * 2 - 1;

          return Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(alignX, 0.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOutCubic,
                child: Container(
                  width: tabWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    border: Border.all(color: colors.edge, width: 1.0),
                  ),
                ),
              ),
              Row(
                children: List.generate(_labels.length, (index) {
                  final isSelected = index == currentIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onPeriodChanged(_periods[index]),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: typo.label.copyWith(
                            fontSize: 12.0,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected ? colors.ink : colors.muted,
                          ),
                          child: Text(_labels[index]),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_segmented_tabs.dart';

/// Periode tanggal yang dipilih pada pemilih rentang waktu (mingguan / bulanan /
/// tahunan / semua).
enum DatePeriod { week, month, yearly, allTime }

/// Pemilih periode tanggal reusable: "Mingguan / Bulanan / Tahunan / Semua".
///
/// Tampilannya sepenuhnya diserahkan ke [QfSegmentedTabs] — tab slider baku
/// aplikasi. Sebelumnya widget ini punya resep sendiri (track `edgeSoft` datar,
/// penanda bergaris `edge`, label `w700`), sehingga di layar statistik ada dua
/// gaya tab yang berdampingan.
///
/// Tidak terikat fitur apa pun — dipakai layar analitik personal maupun grup.
class DatePeriodTabs extends StatelessWidget {
  final DatePeriod selectedPeriod;
  final ValueChanged<DatePeriod> onPeriodChanged;

  const DatePeriodTabs({
    super.key,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });

  static const _periods = [
    DatePeriod.week,
    DatePeriod.month,
    DatePeriod.yearly,
    DatePeriod.allTime,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return QfSegmentedTabs(
      labels: [
        l10n.corePeriodWeekly,
        l10n.corePeriodMonthly,
        l10n.corePeriodYearly,
        l10n.corePeriodAllTime,
      ],
      selectedIndex: _periods.indexOf(selectedPeriod),
      onChanged: (index) => onPeriodChanged(_periods[index]),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';

class CreatePlanSheet extends StatefulWidget {
  final VoidCallback? onCreatePlan;
  const CreatePlanSheet({super.key, this.onCreatePlan});

  @override
  State<CreatePlanSheet> createState() => _CreatePlanSheetState();
}

class _CreatePlanSheetState extends State<CreatePlanSheet> {
  final _nameController = TextEditingController(text: 'Ramadan Challenge');
  String _startType = 'Juz'; // Juz, Surah:Ayat, Halaman
  int _selectedJuz = 1;
  int _targetDays = 30;
  DateTime _targetDate = DateTime(2026, 9, 28);
  final _customStartController = TextEditingController(text: '1');

  @override
  void dispose() {
    _nameController.dispose();
    _customStartController.dispose();
    super.dispose();
  }

  void _selectJuz(int juz) {
    setState(() {
      _selectedJuz = juz;
      _customStartController.text = '$juz';
    });
  }

  void _selectTargetDays(int days) {
    setState(() {
      _targetDays = days;
      _targetDate = DateTime.now().add(Duration(days: days));
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _targetDate = picked;
        _targetDays = picked.difference(DateTime.now()).inDays;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Estimate pages based on selection
    // Total Quran is 604 pages. If Juz 1 is selected, we assume 604 pages left.
    // If Juz 15, we assume ~302 pages left.
    final double estimatedPages = 604 - ((_selectedJuz - 1) * 20.1);
    final double pagesPerDay =
        estimatedPages / (_targetDays <= 0 ? 1 : _targetDays);
    final int roundedPagesPerDay = pagesPerDay.round();

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 1,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Column(
            children: [
              // Top drag handle & header row
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    // Handle bar
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Title and Close
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Plan Baru',
                              style: typography.heading.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.ink,
                                fontSize: 22,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Atur jadwal khatam-mu.',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: colors.edgeSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              LucideIcons.x,
                              color: colors.ink,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(),

              // Form content (scrollable)
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    // 1. Warning banner (Active Plan Constraint)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.accent.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.alertTriangle,
                            color: colors.accent,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Kamu memiliki rencana aktif. Membuat rencana baru akan menonaktifkan rencana saat ini.',
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space4),

                    // 2. NAMA PLAN
                    Text(
                      'NAMA PLAN',
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: colors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: colors.edgeSoft,
                            width: 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: colors.accent,
                            width: 1.5,
                          ),
                        ),
                      ),
                      style: typography.body.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: QurafySpacing.space4),

                    // 3. MULAI DARI
                    Text(
                      'MULAI DARI',
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    // Segmented Selector
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: ['Juz', 'Surah:Ayat', 'Halaman'].map((type) {
                          final isSelected = _startType == type;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _startType = type),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? colors.ink
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  type,
                                  style: typography.body.copyWith(
                                    color: isSelected
                                        ? colors.paper
                                        : colors.muted,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space3),

                    // Quick-select chips (only for Juz selection in this demo, which is standard)
                    if (_startType == 'Juz') ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [1, 5, 10, 15, 20, 29].map((juzNum) {
                          final isSelected = _selectedJuz == juzNum;
                          return GestureDetector(
                            onTap: () => _selectJuz(juzNum),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected ? colors.ink : colors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? colors.ink
                                      : colors.edgeSoft,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '$juzNum',
                                style: typography.body.copyWith(
                                  color: isSelected
                                      ? colors.paper
                                      : colors.muted,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: QurafySpacing.space3),
                      // Custom start input
                      Row(
                        children: [
                          Text(
                            'Atau custom:',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 80,
                            height: 36,
                            child: TextField(
                              controller: _customStartController,
                              keyboardType: TextInputType.number,
                              onChanged: (val) {
                                final parsed = int.tryParse(val);
                                if (parsed != null &&
                                    parsed >= 1 &&
                                    parsed <= 30) {
                                  setState(() {
                                    _selectedJuz = parsed;
                                  });
                                }
                              },
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: colors.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: colors.edgeSoft,
                                    width: 1,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: colors.accent,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              style: typography.body.copyWith(
                                color: colors.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // Dynamic placeholder for other selections
                      Text(
                        'Pilihan kustom untuk $_startType tersedia di Phase 2.',
                        style: typography.caption.copyWith(color: colors.muted),
                      ),
                    ],
                    const SizedBox(height: QurafySpacing.space4),

                    // 4. TARGET SELESAI
                    Text(
                      'TARGET SELESAI',
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [30, 60, 90, 180].map((daysNum) {
                        final isSelected = _targetDays == daysNum;
                        return GestureDetector(
                          onTap: () => _selectTargetDays(daysNum),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected ? colors.ink : colors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? colors.ink
                                    : colors.edgeSoft,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              '$daysNum hari',
                              style: typography.body.copyWith(
                                color: isSelected ? colors.paper : colors.muted,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: QurafySpacing.space3),
                    // Custom Date Picker
                    Row(
                      children: [
                        Text(
                          'Atau tanggal:',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: _pickDate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: colors.edgeSoft,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${_targetDate.day} ${_getMonthName(_targetDate.month)} ${_targetDate.year}',
                                    style: typography.body.copyWith(
                                      color: colors.ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Icon(
                                    LucideIcons.calendar,
                                    color: colors.muted,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: QurafySpacing.space4 + 4),

                    // 5. RINGKASAN PLAN
                    Text(
                      'RINGKASAN PLAN',
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space2),
                    Container(
                      padding: const EdgeInsets.all(QurafySpacing.space3),
                      decoration: BoxDecoration(
                        color: colors.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.accent.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jadwal Harian',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Rencana ini menjadwalkan khatam dari Juz $_selectedJuz sampai 30 selama $_targetDays hari. Target bacaan harian Anda adalah sekitar $roundedPagesPerDay halaman per hari.',
                            style: typography.caption.copyWith(
                              color: colors.body,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Fixed Bottom Button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      final now = DateTime.now();
                      final target = now.add(Duration(days: _targetDays));
                      final startPage = _calculateStartPage();
                      final startDateStr =
                          "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
                      final targetDateStr =
                          "${target.year.toString().padLeft(4, '0')}-${target.month.toString().padLeft(2, '0')}-${target.day.toString().padLeft(2, '0')}";
                      final planName = _nameController.text.trim().isNotEmpty
                          ? _nameController.text.trim()
                          : 'Target Khatam';

                      ReadingPosition startPos;
                      if (_startType == 'Juz') {
                        startPos = ReadingPosition(
                          page: startPage,
                          juz: _selectedJuz,
                        );
                      } else {
                        startPos = ReadingPosition(page: startPage);
                      }

                      try {
                        context.read<KhatamPlanBloc>().add(
                          CreateNewKhatamPlanEvent(
                            CreatePlanParams(
                              name: planName,
                              startDate: startDateStr,
                              targetDate: targetDateStr,
                              startPosition: startPos,
                              startSource: _startType.toLowerCase(),
                            ),
                          ),
                        );
                      } catch (_) {}

                      widget.onCreatePlan?.call();
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.ink,
                      foregroundColor: colors.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Mulai Plan',
                      style: typography.body.copyWith(
                        color: colors.paper,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  int _calculateStartPage() {
    if (_startType == 'Juz') {
      const juzPages = [
        1,
        22,
        42,
        62,
        82,
        102,
        121,
        142,
        162,
        182,
        201,
        222,
        242,
        262,
        282,
        302,
        322,
        342,
        362,
        382,
        402,
        422,
        442,
        462,
        482,
        502,
        522,
        542,
        562,
        582,
      ];
      if (_selectedJuz >= 1 && _selectedJuz <= 30) {
        return juzPages[_selectedJuz - 1];
      }
      return 1;
    } else {
      return int.tryParse(_customStartController.text) ?? 1;
    }
  }

  String _getMonthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agt',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return months[month - 1];
  }
}

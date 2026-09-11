import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_loading_dialog.dart';
import 'package:qurafy_app/features/khatam/domain/entities/reading_position.dart';
import 'package:qurafy_app/features/khatam/domain/repositories/khatam_repository.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';

class CreatePlanSheet extends StatefulWidget {
  final VoidCallback? onCreatePlan;
  final String? planId;
  final String? initialName;
  final int? initialTargetDays;
  final int? initialStartJuz;

  const CreatePlanSheet({
    super.key,
    this.onCreatePlan,
    this.planId,
    this.initialName,
    this.initialTargetDays,
    this.initialStartJuz,
  });

  @override
  State<CreatePlanSheet> createState() => _CreatePlanSheetState();
}

class _CreatePlanSheetState extends State<CreatePlanSheet> {
  late final TextEditingController _nameController;
  String _startType = 'Juz'; // Juz, Surah:Ayat, Halaman
  int _selectedJuz = 1;
  int _targetDays = 30;
  DateTime _targetDate = DateTime.now().add(const Duration(days: 30));
  late final TextEditingController _customStartController;
  bool _isCanceling = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.planId != null && widget.planId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialName ?? 'Ramadan Challenge',
    );
    if (widget.initialTargetDays != null) {
      _targetDays = widget.initialTargetDays!;
      _targetDate = DateTime.now().add(Duration(days: _targetDays));
    }
    if (widget.initialStartJuz != null) {
      _selectedJuz = widget.initialStartJuz!;
    }
    _customStartController = TextEditingController(text: '$_selectedJuz');
  }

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

  Future<bool?> _showCancelConfirmDialog() {
    final colors = context.colors;
    final typography = context.typography;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          'Batalkan Target Khatam?',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Apakah Anda yakin ingin membatalkan rencana khatam ini? Riwayat bacaan yang sudah tercatat akan tetap tersimpan.',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Kembali',
              style: typography.body.copyWith(color: colors.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Ya, Batalkan',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCancelPlan() async {
    final confirm = await _showCancelConfirmDialog();
    if (!mounted || confirm != true) return;

    setState(() {
      _isCanceling = true;
    });

    QfLoadingDialog.show(context);
    context.read<KhatamPlanBloc>().add(CancelKhatamPlanEvent(widget.planId!));
  }

  void _handleSubmitPlan() {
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
      startPos = ReadingPosition(page: startPage, juz: _selectedJuz);
    } else {
      startPos = ReadingPosition(page: startPage);
    }

    setState(() {
      _isSubmitting = true;
    });

    QfLoadingDialog.show(context);

    if (_isEditing) {
      context.read<KhatamPlanBloc>().add(
        RegenerateKhatamPlanEvent(
          planId: widget.planId!,
          targetDate: targetDateStr,
        ),
      );
    } else {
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final double estimatedPages = 604 - ((_selectedJuz - 1) * 20.1);
    final double pagesPerDay =
        estimatedPages / (_targetDays <= 0 ? 1 : _targetDays);
    final int roundedPagesPerDay = pagesPerDay.round();

    return BlocListener<KhatamPlanBloc, KhatamPlanState>(
      listener: (context, state) {
        if (state is KhatamPlanEmpty) {
          if (_isCanceling) {
            _isCanceling = false;
            QfLoadingDialog.hide(context);
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Target khatam berhasil dibatalkan.'),
              ),
            );
          }
        } else if (state is KhatamPlanLoaded) {
          if (_isSubmitting) {
            _isSubmitting = false;
            QfLoadingDialog.hide(context);
            widget.onCreatePlan?.call();
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _isEditing
                      ? 'Target khatam berhasil diperbarui.'
                      : 'Target khatam baru berhasil dibuat.',
                ),
              ),
            );
          }
        } else if (state is KhatamPlanError) {
          if (_isCanceling || _isSubmitting) {
            _isCanceling = false;
            _isSubmitting = false;
            QfLoadingDialog.hide(context);
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.message)));
          }
        }
      },
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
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
                                _isEditing ? 'Atur Plan' : 'Plan Baru',
                                style: typography.heading.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.ink,
                                  fontSize: 22,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isEditing
                                    ? 'Atur atau batalkan target khatam-mu.'
                                    : 'Atur jadwal khatam-mu.',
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
                                color: colors.body,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(color: colors.edgeSoft, height: 1),

                // Form Scrollable Body
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    children: [
                      // 1. NAMA PLAN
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
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Contoh: Ramadan 1447H Challenge',
                          hintStyle: typography.body.copyWith(
                            color: colors.faint,
                          ),
                          filled: true,
                          fillColor: colors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: colors.edgeSoft,
                              width: 1,
                            ),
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
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 2. MULAI DARI
                      Text(
                        'MULAI DARI',
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colors.edgeSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: ['Juz', 'Surah:Ayat', 'Halaman'].map((
                            type,
                          ) {
                            final isSelected = _startType == type;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _startType = type;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colors.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.05,
                                              ),
                                              blurRadius: 2,
                                              offset: const Offset(0, 1),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Text(
                                      type,
                                      style: typography.caption.copyWith(
                                        color: isSelected
                                            ? colors.ink
                                            : colors.muted,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space3),

                      // Start Selection Details
                      if (_startType == 'Juz') ...[
                        Text(
                          'Pilih Juz Awal:',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(30, (index) {
                              final juz = index + 1;
                              final isSelected = _selectedJuz == juz;
                              return GestureDetector(
                                onTap: () => _selectJuz(juz),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colors.accent
                                        : colors.surface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? colors.accent
                                          : colors.edgeSoft,
                                      width: 1,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$juz',
                                      style: typography.body.copyWith(
                                        color: isSelected
                                            ? colors.onAccent
                                            : colors.ink,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: _customStartController,
                          keyboardType: TextInputType.number,
                          style: typography.body.copyWith(color: colors.ink),
                          decoration: InputDecoration(
                            hintText: _startType == 'Halaman'
                                ? 'Nomor Halaman (1-604)'
                                : 'Contoh: 2:255',
                            filled: true,
                            fillColor: colors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: colors.edgeSoft,
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: QurafySpacing.space4 + 4),

                      // 3. TARGET WAKTU
                      Text(
                        'TARGET WAKTU',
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

                      // 4. RINGKASAN PLAN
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

                // Bottom Action Buttons
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _handleSubmitPlan,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.ink,
                            foregroundColor: colors.paper,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            _isEditing ? 'Perbarui Plan' : 'Mulai Plan',
                            style: typography.body.copyWith(
                              color: colors.paper,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      if (_isEditing) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _handleCancelPlan,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: colors.edge, width: 1.0),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Batalkan Target Khatam',
                              style: typography.body.copyWith(
                                color: colors.muted,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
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

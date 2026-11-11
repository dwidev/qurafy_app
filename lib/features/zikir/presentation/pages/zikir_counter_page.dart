import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import '../../domain/entities/tasflow.dart';
import '../../domain/entities/zikir_reading.dart';
import '../../domain/zikir_catalog.dart';
import '../cubit/zikir_counter_cubit.dart';
import '../cubit/zikir_counter_state.dart';

/// Penghitung zikir dengan bentangan tasbih melengkung dari atas ke bawah.
///
/// Tiap ketukan menggeser butir satu langkah menuruni lengkungan, dengan butir
/// di titik fokus yang menyala hijau. Tombol "Ulangi" disembunyikan (bukan
/// sekadar dinonaktifkan) selama hitungan masih nol: `QfButton` yang mati
/// memaksa latar `surface`, sehingga muncul kotak abu-abu yang mengganggu.
///
/// Hitungan, target, dan perpindahan langkah Tasflow dipegang
/// [ZikirCounterCubit]; layar ini hanya menggambar dan memilih getaran.
///
/// shortcut: hitungan belum dipersist, simpan ke `shared_preferences` saat
/// fitur ini masuk domain.
class ZikirCounterPage extends StatelessWidget {
  const ZikirCounterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ZikirCounterCubit>(),
      child: const _ZikirCounterView(),
    );
  }
}

class _ZikirCounterView extends StatefulWidget {
  const _ZikirCounterView();

  @override
  State<_ZikirCounterView> createState() => _ZikirCounterViewState();
}

class _ZikirCounterViewState extends State<_ZikirCounterView>
    with SingleTickerProviderStateMixin {
  /// Denyut cincin pada butir fokus setiap kali hitungan bertambah.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  ZikirCounterState get _state => context.read<ZikirCounterCubit>().state;

  int get _count => _state.count;

  double get _beadStep => _state.beadStep.toDouble();

  int get _target => _state.target;

  ZikirReading get _reading => _state.reading;

  bool get _flowActive => _state.isFlowActive;

  bool get _flowFinished => _state.isFlowFinished;

  bool get _isReached => _state.isReached;

  void _onTapStrand(TapDownDetails details) {
    final result = context.read<ZikirCounterCubit>().tap();
    if (result == ZikirTapResult.ignored) return;

    HapticFeedback.selectionClick();
    _pulse.forward(from: 0.0);

    if (result != ZikirTapResult.counted) _longVibration();
  }

  /// Flutter tidak punya API durasi getaran, jadi target tercapai atau langkah
  /// Tasflow selesai ditandai beberapa ketukan berat berurutan supaya terasa
  /// lebih lama daripada ketukan hitungan biasa.
  Future<void> _longVibration() async {
    for (var i = 0; i < 4; i++) {
      await HapticFeedback.vibrate();
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
  }

  void _reset() {
    HapticFeedback.lightImpact();
    context.read<ZikirCounterCubit>().reset();
  }

  Future<void> _openTasflow() async {
    HapticFeedback.selectionClick();

    final result = await showModalBottomSheet<List<TasflowStep>>(
      context: context,
      backgroundColor: context.colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _TasflowSheet(steps: _state.tasflow.steps),
    );

    if (result == null || !mounted) return;
    context.read<ZikirCounterCubit>().applyFlow(result);
  }

  /// Bacaan diganti lewat sheet, dan hitungan kembali ke nol karena angka lama
  /// milik bacaan sebelumnya.
  Future<void> _pickReading() async {
    HapticFeedback.selectionClick();

    final colors = context.colors;
    final typography = context.typography;

    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20.0, 10.0, 20.0, 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                'Pilih bacaan',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              ...List.generate(kZikirReadings.length, (index) {
                final reading = kZikirReadings[index];
                final isSelected = index == _state.readingIndex;

                return InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(index),
                  borderRadius: BorderRadius.circular(12.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: QurafySpacing.space3,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reading.arabic,
                                textDirection: TextDirection.rtl,
                                style: typography.arabic.copyWith(
                                  color: colors.ink,
                                  fontSize: 22.0,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                '${reading.latin} · ${reading.meaning}',
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            LucideIcons.check,
                            size: 18.0,
                            color: colors.accent,
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !mounted) return;
    context.read<ZikirCounterCubit>().selectReading(selected);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZikirCounterCubit>();

    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Tasbih Digital',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Tasflow',
            icon: Icon(LucideIcons.workflow, color: colors.ink, size: 20),
            onPressed: _openTasflow,
          ),
          const SizedBox(width: QurafySpacing.space2),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space5,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_flowActive)
                InkWell(
                  onTap: _openTasflow,
                  borderRadius: BorderRadius.circular(10.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.workflow,
                          size: 15.0,
                          color: colors.muted,
                        ),
                        const SizedBox(width: QurafySpacing.space2),
                        Text(
                          _flowFinished
                              ? 'Tasflow selesai'
                              : 'Langkah ${_state.tasflow.stepIndex + 1} '
                                    'dari ${_state.tasflow.steps.length}',
                          style: typography.caption.copyWith(
                            color: colors.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Ubah',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                const QfSectionLabel('Target'),
                const SizedBox(height: QurafySpacing.space2),
                QfSegmentedTabs(
                  labels: [for (final target in kZikirTargets) target.label],
                  selectedIndex: _state.targetIndex,
                  height: 38.0,
                  onChanged: (index) =>
                      context.read<ZikirCounterCubit>().selectTarget(index),
                ),
                const SizedBox(height: QurafySpacing.space2),
              ],

              // Seluruh area tasbih bisa diketuk — jempol pengguna bergerak
              // saat berzikir, tidak selalu tepat di butirnya. Bacaan dan
              // hitungan melayang di tengah, sejajar titik fokus lengkungan.
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: _onTapStrand,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRect(
                          // Pendar di tepi atas dan bawah: butir yang keluar
                          // layar memudar, bukan terpotong garis lurus.
                          child: ShaderMask(
                            shaderCallback: (rect) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.white,
                                Colors.white,
                                Colors.transparent,
                              ],
                              stops: [0.0, 0.09, 0.91, 1.0],
                            ).createShader(rect),
                            blendMode: BlendMode.dstIn,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: _beadStep),
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, _) => AnimatedBuilder(
                                animation: _pulse,
                                builder: (context, _) => SizedBox.expand(
                                  child: CustomPaint(
                                    painter: _TasbihArcPainter(
                                      step: value,
                                      pulse: _pulse.value,
                                      colors: colors,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: 0.72,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: QurafySpacing.space6,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                InkWell(
                                  onTap: _flowActive
                                      ? _openTasflow
                                      : _pickReading,
                                  borderRadius: BorderRadius.circular(10.0),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 2.0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: Alignment.centerLeft,
                                                child: Text(
                                                  _reading.arabic,
                                                  textDirection:
                                                      TextDirection.rtl,
                                                  maxLines: 1,
                                                  style: typography.arabic
                                                      .copyWith(
                                                        color: colors.ink,
                                                        fontSize: 34.0,
                                                        height: 1.3,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            if (!_flowActive) ...[
                                              const SizedBox(width: 4.0),
                                              Icon(
                                                LucideIcons.chevronDown,
                                                size: 16.0,
                                                color: colors.muted,
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2.0),
                                        Text(
                                          _reading.latin,
                                          style: typography.caption.copyWith(
                                            color: colors.muted,
                                            fontSize: 12.0,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        '$_count',
                                        style: typography.heading.copyWith(
                                          color: colors.ink,
                                          fontSize: 88.0,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: -2.5,
                                          height: 1.0,
                                        ),
                                      ),
                                      if (_target > 0)
                                        Text(
                                          ' / $_target',
                                          style: typography.heading.copyWith(
                                            color: colors.muted,
                                            fontSize: 24.0,
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: -0.3,
                                            height: 1.0,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  height: 22.0,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    child: _flowFinished
                                        ? Text(
                                            'Tasflow selesai',
                                            key: const ValueKey('flow-done'),
                                            style: typography.caption.copyWith(
                                              color: colors.accent,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          )
                                        : _isReached
                                        ? Text(
                                            'Target tercapai',
                                            key: const ValueKey('reached'),
                                            style: typography.caption.copyWith(
                                              color: colors.accent,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          )
                                        : Text(
                                            'Ketuk di mana pun untuk menghitung',
                                            key: const ValueKey('hint'),
                                            style: typography.caption.copyWith(
                                              color: colors.faint,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: QurafySpacing.space3),
                                AnimatedOpacity(
                                  opacity: _count > 0 ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOut,
                                  child: IgnorePointer(
                                    ignoring: _count == 0,
                                    child: QfButton(
                                      label: 'Ulangi',
                                      icon: LucideIcons.rotateCcw,
                                      variant: QfButtonVariant.ghost,
                                      size: QfButtonSize.sm,
                                      pill: true,
                                      onPressed: _reset,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lengkungan tasbih dari puncak layar ke bawah, butirnya bola bercahaya.
///
/// Butir diletakkan lewat `PathMetric`, jadi posisi dan arahnya selalu mengikuti
/// lengkungan — bukan dihitung manual dengan sin/cos yang gampang meleset.
class _TasbihArcPainter extends CustomPainter {
  _TasbihArcPainter({
    required this.step,
    required this.pulse,
    required this.colors,
  });

  final double step;
  final double pulse;
  final QurafyColors colors;

  static const double _spacing = 36.0;
  static const double _beadRadius = 13.5;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.6, -60.0)
      ..quadraticBezierTo(
        size.width * 1.18,
        size.height * 0.5,
        size.width * 0.44,
        size.height + 60.0,
      );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = colors.edgeSoft,
    );

    final metric = path.computeMetrics().first;
    final total = metric.length;
    final focusOffset = total / 2.0;

    // Jumlah butir dibuat genap supaya titik fokus (tengah lengkungan) selalu
    // jatuh tepat di satu butir saat lengkungan diam. Jarak butir diratakan ke
    // panjang lengkungan, jadi tidak ada dua butir yang bertumpuk.
    var beadCount = math.max(2, (total / _spacing).floor());
    if (beadCount.isOdd) beadCount--;
    final slot = total / beadCount;

    final focusTangent = metric.getTangentForOffset(focusOffset);

    // Butir terdekat ke titik fokus diwarnai hijau. Sorotan (pendar, lingkaran
    // luar, denyut) tetap diam di titik fokus, jadi yang terlihat bergerak
    // hanya tasbihnya.
    var focusIndex = 0;
    var smallestGap = double.infinity;
    for (var i = 0; i < beadCount; i++) {
      final gap = (((i + step) * slot) % total - focusOffset).abs();
      if (gap < smallestGap) {
        smallestGap = gap;
        focusIndex = i;
      }
    }

    for (var i = 0; i < beadCount; i++) {
      final distance = ((i + step) * slot) % total;
      final tangent = metric.getTangentForOffset(distance);
      if (tangent == null) continue;

      _drawBead(canvas, tangent.position, _beadRadius, i == focusIndex);
    }

    // Pendar, bulatan luar, dan denyut digambar sekali di titik fokus, bukan
    // menempel pada butir terdekat. Dengan begitu sorotan tidak melompat dari
    // butir ke butir saat lengkungan bergerak — yang bergerak hanya tasbihnya.
    if (focusTangent == null) return;
    final focus = focusTangent.position;
    final haloRadius = _beadRadius * 2.6;

    canvas.drawCircle(
      focus,
      haloRadius,
      Paint()
        ..shader = ui.Gradient.radial(focus, haloRadius, [
          colors.accent.withValues(alpha: 0.22),
          colors.accent.withValues(alpha: 0.0),
        ]),
    );

    canvas.drawCircle(
      focus,
      _beadRadius + 3.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = colors.accent.withValues(alpha: 0.45),
    );

    if (pulse > 0.0 && pulse < 1.0) {
      final bloom = Curves.easeOutCubic.transform(pulse);
      canvas.drawCircle(
        focus,
        _beadRadius + 4.0 + 10.0 * bloom,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = colors.accent.withValues(alpha: 0.45 * (1.0 - pulse)),
      );
    }
  }

  /// Bola dengan sorotan di kiri-atas dan bayangan tipis di tepi. Butir fokus
  /// memakai `accent` sebagai warna dasar.
  void _drawBead(Canvas canvas, Offset center, double radius, bool focused) {
    final base = focused ? colors.accent : colors.edge;
    final light = Color.lerp(base, Colors.white, focused ? 0.5 : 0.65)!;
    final shade = Color.lerp(base, Colors.black, focused ? 0.3 : 0.08)!;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          center.translate(-radius * 0.35, -radius * 0.4),
          radius * 1.35,
          [light, base, shade],
          [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = shade.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _TasbihArcPainter oldDelegate) =>
      oldDelegate.step != step ||
      oldDelegate.pulse != pulse ||
      oldDelegate.colors != colors;
}

/// Sheet penyusun Tasflow: daftar langkah berurutan yang bisa ditambah, diubah,
/// dan dihapus. Menutup sheet dengan daftar kosong mematikan Tasflow.
class _TasflowSheet extends StatefulWidget {
  final List<TasflowStep> steps;

  const _TasflowSheet({required this.steps});

  @override
  State<_TasflowSheet> createState() => _TasflowSheetState();
}

class _TasflowSheetState extends State<_TasflowSheet> {
  late List<TasflowStep> _steps = List.of(widget.steps);

  Future<void> _addStep() async {
    final step = await _editStep(
      const TasflowStep(readingIndex: 0, target: 33),
      'Tambah langkah',
    );
    if (step == null) return;

    setState(() => _steps = [..._steps, step]);
  }

  Future<void> _editStepAt(int index) async {
    final step = await _editStep(_steps[index], 'Ubah langkah ${index + 1}');
    if (step == null) return;

    setState(() {
      final next = List.of(_steps);
      next[index] = step;
      _steps = next;
    });
  }

  Future<TasflowStep?> _editStep(TasflowStep initial, String title) {
    return showModalBottomSheet<TasflowStep>(
      context: context,
      backgroundColor: context.colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FlowStepEditSheet(initial: initial, title: title),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: context.mediaQuery.size.height * 0.78,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20.0, 10.0, 20.0, 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                'Tasflow',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                'Rangkaian zikir berurutan. Hitungan pindah bacaan sendiri '
                'begitu satu langkah selesai.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space5),

              if (_steps.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
                  child: Text(
                    'Belum ada langkah.',
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 12.5,
                    ),
                  ),
                )
              else
                ...List.generate(
                  _steps.length,
                  (index) => _StepRow(
                    index: index,
                    step: _steps[index],
                    reading: kZikirReadings[_steps[index].readingIndex],
                    isFirst: index == 0,
                    onTap: () => _editStepAt(index),
                    onRemove: () =>
                        setState(() => _steps = [..._steps]..removeAt(index)),
                  ),
                ),

              _AddStepRow(connected: _steps.isNotEmpty, onTap: _addStep),
              const SizedBox(height: QurafySpacing.space5),

              if (_steps.isNotEmpty) ...[
                QfButton(
                  label: 'Simpan tasflow',
                  variant: QfButtonVariant.dark,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(_steps),
                ),
                const SizedBox(height: QurafySpacing.space2),
              ],
              if (widget.steps.isNotEmpty)
                QfButton(
                  label: 'Matikan tasflow',
                  variant: QfButtonVariant.ghost,
                  expand: true,
                  onPressed: () =>
                      Navigator.of(context).pop(const <TasflowStep>[]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu simpul pada garis waktu Tasflow: nomor langkah di jalur vertikal, bacaan
/// Arab beserta latinnya di kanan, disambung garis tipis ke langkah berikutnya.
class _StepRow extends StatelessWidget {
  final int index;
  final TasflowStep step;
  final ZikirReading reading;
  final bool isFirst;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _StepRow({
    required this.index,
    required this.step,
    required this.reading,
    required this.isFirst,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 24.0,
              child: Column(
                children: [
                  Container(
                    width: 1.0,
                    height: 2.0,
                    color: isFirst ? Colors.transparent : colors.edgeSoft,
                  ),
                  Container(
                    width: 24.0,
                    height: 24.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.edge, width: 1.0),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Expanded(child: _TimelineLine()),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(
                  top: 2.0,
                  bottom: QurafySpacing.space6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  reading.arabic,
                                  textDirection: TextDirection.rtl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: typography.arabic.copyWith(
                                    color: colors.ink,
                                    fontSize: 17.0,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                              const SizedBox(width: QurafySpacing.space2),
                              Text(
                                '${step.target}x',
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            reading.latin,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus langkah',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.trash2,
                        size: 16.0,
                        color: colors.faint,
                      ),
                      onPressed: onRemove,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol tambah langkah baru di ujung garis waktu Tasflow.
class _AddStepRow extends StatelessWidget {
  final bool connected;
  final VoidCallback onTap;

  const _AddStepRow({required this.connected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.0),
      child: Row(
        children: [
          SizedBox(
            width: 24.0,
            child: Column(
              children: [
                Container(
                  width: 1.0,
                  height: 8.0,
                  color: connected ? colors.edgeSoft : Colors.transparent,
                ),
                Container(
                  width: 24.0,
                  height: 24.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.accent, width: 1.0),
                  ),
                  child: Icon(
                    LucideIcons.plus,
                    size: 13.0,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(height: 8.0),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Text(
            'Tambah langkah',
            style: typography.body.copyWith(
              color: colors.accent,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Garis tipis vertikal yang menyambung satu simpul Tasflow ke simpul lain.
class _TimelineLine extends StatelessWidget {
  const _TimelineLine();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1.0, color: context.colors.edgeSoft);
  }
}

/// Sheet pemilih isi satu langkah: bacaan dan jumlah hitungannya.
class _FlowStepEditSheet extends StatefulWidget {
  final TasflowStep initial;
  final String title;

  const _FlowStepEditSheet({required this.initial, required this.title});

  @override
  State<_FlowStepEditSheet> createState() => _FlowStepEditSheetState();
}

class _FlowStepEditSheetState extends State<_FlowStepEditSheet> {
  static const List<String> _countLabels = ['33', '99', '100'];
  static const List<int> _countValues = [33, 99, 100];

  late int _readingIndex = widget.initial.readingIndex;
  late int _countIndex = math.max(
    0,
    _countValues.indexOf(widget.initial.target),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: context.mediaQuery.size.height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20.0, 10.0, 20.0, 20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                widget.title,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),

              ...List.generate(kZikirReadings.length, (index) {
                final reading = kZikirReadings[index];
                final isSelected = index == _readingIndex;

                return InkWell(
                  onTap: () => setState(() => _readingIndex = index),
                  borderRadius: BorderRadius.circular(12.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: QurafySpacing.space3,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reading.arabic,
                                textDirection: TextDirection.rtl,
                                style: typography.arabic.copyWith(
                                  color: colors.ink,
                                  fontSize: 22.0,
                                ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                reading.latin,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            LucideIcons.check,
                            size: 18.0,
                            color: colors.accent,
                          ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: QurafySpacing.space3),
              Text(
                'Jumlah',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              QfSegmentedTabs(
                labels: _countLabels,
                selectedIndex: _countIndex,
                height: 38.0,
                onChanged: (index) => setState(() => _countIndex = index),
              ),
              const SizedBox(height: QurafySpacing.space5),
              QfButton(
                label: 'Simpan langkah',
                variant: QfButtonVariant.dark,
                expand: true,
                onPressed: () => Navigator.of(context).pop(
                  TasflowStep(
                    readingIndex: _readingIndex,
                    target: _countValues[_countIndex],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

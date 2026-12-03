import 'package:flutter/material.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';

/// Isi panel "Warna": pemilih warna huruf blok ayat & terjemahan.
///
/// Kotak gradasi bisa digeser untuk memilih saturasi & kecerahan, ditambah
/// slider rona dan transparansi — pola yang sama dengan color picker desktop.
class ShareCardColorPicker extends StatefulWidget {
  final Color? value;
  final ValueChanged<Color?> onChanged;

  const ShareCardColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<ShareCardColorPicker> createState() => _ShareCardColorPickerState();
}

class _ShareCardColorPickerState extends State<ShareCardColorPicker> {
  static const double _areaHeight = 150.0;
  static const double _barHeight = 22.0;

  late HSVColor _hsv;
  late double _alpha;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final value = widget.value;
    _hsv = HSVColor.fromColor(value ?? context.colors.accent);
    _alpha = value?.a ?? 1.0;
  }

  @override
  void didUpdateWidget(covariant ShareCardColorPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    if (value == null) {
      if (oldWidget.value != null) {
        _hsv = HSVColor.fromColor(context.colors.accent);
        _alpha = 1.0;
      }
      return;
    }
    if (value.toARGB32() == _color.toARGB32()) return;
    final hsv = HSVColor.fromColor(value);
    _hsv = hsv.saturation == 0.0 ? hsv.withHue(_hsv.hue) : hsv;
    _alpha = value.a;
  }

  Color get _color => _hsv.withAlpha(_alpha).toColor();

  void _emit() => widget.onChanged(_color);

  void _setSaturationValue(Offset position, Size size) {
    final saturation = (position.dx / size.width).clamp(0.0, 1.0);
    final value = 1.0 - (position.dy / size.height).clamp(0.0, 1.0);
    setState(() {
      _hsv = _hsv.withSaturation(saturation).withValue(value);
    });
    _emit();
  }

  void _setHue(double position, double width) {
    setState(() {
      _hsv = _hsv.withHue((position / width).clamp(0.0, 1.0) * 360.0);
    });
    _emit();
  }

  void _setAlpha(double position, double width) {
    setState(() => _alpha = (position / width).clamp(0.0, 1.0));
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ShareCardColorPreviewSwatch(color: _color),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                l10n.shareCardPickTextColor,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  color: colors.muted,
                ),
              ),
            ),
            TextButton(
              onPressed: widget.value == null
                  ? null
                  : () => widget.onChanged(null),
              child: Text(l10n.shareCardAuto),
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space2),
        _buildSaturationValueArea(colors),
        const SizedBox(height: QurafySpacing.space3),
        _buildHueBar(colors),
        const SizedBox(height: QurafySpacing.space3),
        _buildAlphaBar(colors),
      ],
    );
  }

  Widget _buildSaturationValueArea(QurafyColors colors) {
    return SizedBox(
      height: _areaHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, _areaHeight);
          return GestureDetector(
            key: const ValueKey('share_card_color_area'),
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) =>
                _setSaturationValue(details.localPosition, size),
            onPanUpdate: (details) =>
                _setSaturationValue(details.localPosition, size),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.0),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: HSVColor.fromAHSV(
                        1.0,
                        _hsv.hue,
                        1.0,
                        1.0,
                      ).toColor(),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white,
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.95),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: _hsv.saturation * size.width - 8.0,
                    top: (1.0 - _hsv.value) * size.height - 8.0,
                    child: IgnorePointer(
                      child: Container(
                        width: 16.0,
                        height: 16.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.0),
                          boxShadow: [
                            BoxShadow(
                              color: colors.ink.withValues(alpha: 0.28),
                              blurRadius: 4.0,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHueBar(QurafyColors colors) {
    return SizedBox(
      height: _barHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            key: const ValueKey('share_card_hue_bar'),
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) => _setHue(details.localPosition.dx, width),
            onPanUpdate: (details) => _setHue(details.localPosition.dx, width),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_barHeight / 2),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            HSVColor.fromAHSV(1.0, 0.0, 1.0, 1.0).toColor(),
                            HSVColor.fromAHSV(1.0, 60.0, 1.0, 1.0).toColor(),
                            HSVColor.fromAHSV(1.0, 120.0, 1.0, 1.0).toColor(),
                            HSVColor.fromAHSV(1.0, 180.0, 1.0, 1.0).toColor(),
                            HSVColor.fromAHSV(1.0, 240.0, 1.0, 1.0).toColor(),
                            HSVColor.fromAHSV(1.0, 300.0, 1.0, 1.0).toColor(),
                            HSVColor.fromAHSV(1.0, 359.9, 1.0, 1.0).toColor(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: _hsv.hue / 360.0 * width - 4.0,
                    top: 2.0,
                    bottom: 2.0,
                    child: IgnorePointer(
                      child: Container(
                        width: 8.0,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4.0),
                          border: Border.all(color: colors.edge),
                          boxShadow: [
                            BoxShadow(
                              color: colors.ink.withValues(alpha: 0.2),
                              blurRadius: 3.0,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAlphaBar(QurafyColors colors) {
    return SizedBox(
      height: _barHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            key: const ValueKey('share_card_alpha_bar'),
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) => _setAlpha(details.localPosition.dx, width),
            onPanUpdate: (details) =>
                _setAlpha(details.localPosition.dx, width),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_barHeight / 2),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: ShareCardCheckerBoardPainter(
                        light: colors.surface,
                        dark: colors.edge,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _color.withValues(alpha: 0.0),
                            _color.withValues(alpha: 1.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: _alpha * width - 4.0,
                    top: 2.0,
                    bottom: 2.0,
                    child: IgnorePointer(
                      child: Container(
                        width: 8.0,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4.0),
                          border: Border.all(color: colors.edge),
                          boxShadow: [
                            BoxShadow(
                              color: colors.ink.withValues(alpha: 0.2),
                              blurRadius: 3.0,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Contoh warna terpilih di atas papan catur transparansi.
class ShareCardColorPreviewSwatch extends StatelessWidget {
  final Color color;

  const ShareCardColorPreviewSwatch({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8.0),
      child: SizedBox(
        width: 26.0,
        height: 26.0,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: ShareCardCheckerBoardPainter(
                  light: colors.surface,
                  dark: colors.edgeSoft,
                ),
              ),
            ),
            Positioned.fill(child: ColoredBox(color: color)),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: colors.edge),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Papan catur untuk menunjukkan transparansi warna.
class ShareCardCheckerBoardPainter extends CustomPainter {
  static const double _cell = 6.0;

  final Color light;
  final Color dark;

  const ShareCardCheckerBoardPainter({required this.light, required this.dark});

  @override
  void paint(Canvas canvas, Size size) {
    final lightPaint = Paint()..color = light;
    final darkPaint = Paint()..color = dark;
    canvas.drawRect(Offset.zero & size, lightPaint);
    for (var y = 0.0; y < size.height; y += _cell) {
      for (var x = 0.0; x < size.width; x += _cell) {
        final isDark = ((x / _cell).floor() + (y / _cell).floor()).isEven;
        if (!isDark) continue;
        canvas.drawRect(Rect.fromLTWH(x, y, _cell, _cell), darkPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant ShareCardCheckerBoardPainter oldDelegate) =>
      oldDelegate.light != light || oldDelegate.dark != dark;
}

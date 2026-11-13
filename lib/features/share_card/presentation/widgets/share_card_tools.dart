import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/chips/qf_pill.dart';
import '../../../../core/widgets/inputs/qf_segmented_tabs.dart';
import 'share_card_data.dart';
import 'share_card_templates.dart';

/// Satu alat di bar bawah layar kartu bagikan.
class ShareCardTool {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Alat yang panelnya sedang terbuka — ikon dan labelnya naik ke `accent`.
  final bool active;

  const ShareCardTool({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });
}

/// Tinggi bar alat tanpa inset bawah — dipakai halaman untuk ukuran panel
/// minimum saat tertutup.
const double kShareCardToolBarHeight = 64.0;

/// Baris alat di bawah pratinjau kartu: Rasio, Font, Latar, Isi.
///
/// Tiap alat membuka panel setelan di bawah baris ini, jadi pratinjau ikut
/// terdorong naik.
class ShareCardToolBar extends StatelessWidget {
  final List<ShareCardTool> tools;

  const ShareCardToolBar({super.key, required this.tools});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space2,
          vertical: 6.0,
        ),
        child: Row(
          children: [
            for (final tool in tools)
              Expanded(
                child: InkWell(
                  onTap: tool.onTap,
                  borderRadius: BorderRadius.circular(12.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tool.icon,
                          size: 18.0,
                          color: tool.active ? colors.accent : colors.ink,
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          tool.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            fontSize: 9.5,
                            color: tool.active ? colors.accent : colors.muted,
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
    );
  }
}

/// Bingkai panel alat: judul & tombol tutup tetap, isi digulir.
///
/// Isi panel alat: judul, tombol tutup, dan setelan. Pembungkus gulirnya milik
/// sheet, jadi geseran bisa menaikkan panel sekaligus menggulir setelan.
class ShareCardToolPanel extends StatelessWidget {
  final String title;
  final VoidCallback onClose;
  final Widget child;

  const ShareCardToolPanel({
    super.key,
    required this.title,
    required this.onClose,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space6,
        QurafySpacing.space2,
        QurafySpacing.space6,
        QurafySpacing.space4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: QurafySpacing.space2),
          Text(
            title,
            style: typography.label.copyWith(fontSize: 12.5, color: colors.ink),
          ),
          const SizedBox(height: QurafySpacing.space2),
          child,
        ],
      ),
    );
  }
}

/// Isi panel "Rasio": pilihan 4:5 / 9:16 / 16:9 + ukuran ekspor.
class ShareCardRatioPicker extends StatelessWidget {
  final ShareCardRatio selected;
  final ValueChanged<ShareCardRatio> onChanged;

  const ShareCardRatioPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QfSegmentedTabs(
          labels: [for (final ratio in ShareCardRatio.values) ratio.label],
          selectedIndex: selected.index,
          onChanged: (index) => onChanged(ShareCardRatio.values[index]),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          'Diekspor 1080 × ${(1080 / selected.aspectRatio).round()} px',
          style: typography.caption.copyWith(
            fontSize: 10.5,
            color: colors.faint,
          ),
        ),
      ],
    );
  }
}

/// Isi panel "Font ayat".
class ShareCardFontPicker extends StatelessWidget {
  final ShareCardFont selected;
  final ValueChanged<ShareCardFont> onChanged;

  const ShareCardFontPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: QurafySpacing.space2,
      runSpacing: QurafySpacing.space2,
      children: [
        for (final font in ShareCardFont.values)
          QfPill(
            label: font.label,
            isSelected: selected == font,
            onTap: () => onChanged(font),
          ),
      ],
    );
  }
}

/// Isi panel "Latar": foto, blur, gradasi, dan efek cahaya.
///
/// Foto adalah latarnya; gradasi dan cahaya hanya lapisan opsional di atasnya.
class ShareCardBackdropPicker extends StatelessWidget {
  final ShareCardBackdrop selected;
  final ValueChanged<ShareCardBackdrop> onChanged;

  final double opacity;
  final ValueChanged<double> onOpacityChanged;

  final double blur;
  final ValueChanged<double> onBlurChanged;

  /// Gradasi latar aktif. Bisa dipakai di gaya kartu mana pun.
  final ShareCardGradient? gradient;
  final ValueChanged<ShareCardGradient?> onGradientChanged;

  final double gradientOpacity;
  final ValueChanged<double> onGradientOpacityChanged;

  final double glow;
  final ValueChanged<double> onGlowChanged;

  const ShareCardBackdropPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.opacity,
    required this.onOpacityChanged,
    required this.blur,
    required this.onBlurChanged,
    required this.gradient,
    required this.onGradientChanged,
    required this.gradientOpacity,
    required this.onGradientOpacityChanged,
    required this.glow,
    required this.onGlowChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    Widget sectionLabel(String text, String? value) => Row(
      children: [
        Text(
          text,
          style: typography.caption.copyWith(
            fontSize: 10.5,
            color: colors.faint,
          ),
        ),
        const Spacer(),
        Text(
          value ?? '',
          style: typography.caption.copyWith(
            fontSize: 10.5,
            color: colors.muted,
          ),
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionLabel('Foto', selected.label),
        const SizedBox(height: QurafySpacing.space2),
        SizedBox(
          height: 58.0,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: EdgeInsets.zero,
            itemCount: ShareCardBackdrop.values.length,
            separatorBuilder: (context, index) => const SizedBox(width: 6.0),
            itemBuilder: (context, index) {
              final backdrop = ShareCardBackdrop.values[index];
              final isSelected = backdrop == selected;

              return Semantics(
                button: true,
                selected: isSelected,
                label: backdrop.label,
                child: GestureDetector(
                  key: ValueKey(backdrop),
                  onTap: () => onChanged(backdrop),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    width: 58.0,
                    height: 58.0,
                    padding: const EdgeInsets.all(3.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16.0),
                      border: Border.all(
                        color: isSelected ? colors.accent : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: backdrop.asset == null ? colors.edgeSoft : null,
                        borderRadius: BorderRadius.circular(11.0),
                        image: backdrop.asset == null
                            ? null
                            : DecorationImage(
                                image: AssetImage(backdrop.asset!),
                                fit: BoxFit.cover,
                              ),
                      ),
                      child: backdrop.asset == null
                          ? Icon(
                              LucideIcons.ban,
                              size: 18.0,
                              color: colors.muted,
                            )
                          : null,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (selected != ShareCardBackdrop.none) ...[
          const SizedBox(height: QurafySpacing.space3),
          _BackdropSlider(
            label: 'Opasitas foto',
            value: opacity,
            min: 0.15,
            max: 0.95,
            valueLabel: '${(opacity * 100).round()}%',
            onChanged: onOpacityChanged,
          ),
          const SizedBox(height: QurafySpacing.space4),
          _BackdropSlider(
            label: 'Blur foto',
            value: blur,
            min: 0.0,
            max: 24.0,
            valueLabel: blur < 0.5 ? 'Mati' : blur.round().toString(),
            onChanged: onBlurChanged,
          ),
        ],
        const SizedBox(height: QurafySpacing.space3),
        sectionLabel('Gradien', gradient?.label ?? 'Tanpa'),
        const SizedBox(height: QurafySpacing.space2),
        SizedBox(
          height: 42.0,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: EdgeInsets.zero,
            itemCount: ShareCardGradient.values.length + 1,
            separatorBuilder: (context, index) => const SizedBox(width: 6.0),
            itemBuilder: (context, index) {
              final isNone = index == 0;
              final item = isNone ? null : ShareCardGradient.values[index - 1];
              final isSelected = gradient == item;

              return Semantics(
                button: true,
                selected: isSelected,
                label: item?.label ?? 'Tanpa gradien',
                child: GestureDetector(
                  key: isNone
                      ? const ValueKey('gradient-none')
                      : ValueKey<ShareCardGradient>(item!),
                  onTap: () => onGradientChanged(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    width: 30.0,
                    height: 30.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? colors.accent : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isNone ? colors.edgeSoft : null,
                        shape: BoxShape.circle,
                        gradient: isNone
                            ? null
                            : LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: shareCardGradientColors(item!, colors),
                              ),
                      ),
                      child: isNone
                          ? Icon(
                              LucideIcons.ban,
                              size: 14.0,
                              color: colors.muted,
                            )
                          : null,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        if (gradient != null && selected != ShareCardBackdrop.none)
          _BackdropSlider(
            label: 'Kepekatan gradien',
            value: gradientOpacity,
            min: 0.1,
            max: 1.0,
            valueLabel: '${(gradientOpacity * 100).round()}%',
            onChanged: onGradientOpacityChanged,
          ),
        const SizedBox(height: QurafySpacing.space4),
        _BackdropSlider(
          label: 'Efek cahaya',
          value: glow,
          min: 0.0,
          max: 1.0,
          valueLabel: glow < 0.01 ? 'Mati' : '${(glow * 100).round()}%',
          onChanged: onGlowChanged,
        ),
      ],
    );
  }
}

/// Baris setelan slider di panel latar. Satu bentuk untuk semua.
class _BackdropSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String valueLabel;
  final ValueChanged<double> onChanged;

  const _BackdropSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                label,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  color: colors.muted,
                ),
              ),
              const Spacer(),
              Text(
                valueLabel,
                style: typography.caption.copyWith(
                  fontSize: 11.0,
                  color: colors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2.0),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: colors.accent,
              inactiveTrackColor: colors.edgeSoft,
              thumbColor: colors.accent,
              overlayColor: colors.accent.withValues(alpha: 0.10),
              trackHeight: 2.5,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 7.0,
                elevation: 1.0,
                pressedElevation: 1.0,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
              tickMarkShape: SliderTickMarkShape.noTickMark,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              padding: EdgeInsets.zero,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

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
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _PreviewSwatch(color: _color),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                'Pilih warna teks',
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
              child: const Text('Otomatis'),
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
                      painter: _CheckerBoardPainter(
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

class _PreviewSwatch extends StatelessWidget {
  final Color color;

  const _PreviewSwatch({required this.color});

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
                painter: _CheckerBoardPainter(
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

class _CheckerBoardPainter extends CustomPainter {
  static const double _cell = 6.0;

  final Color light;
  final Color dark;

  const _CheckerBoardPainter({required this.light, required this.dark});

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
  bool shouldRepaint(covariant _CheckerBoardPainter oldDelegate) =>
      oldDelegate.light != light || oldDelegate.dark != dark;
}

/// Isi panel "Elemen": pilih bagian kartu yang ditampilkan.
///
/// Multi-pilih dan bebas — ayat maupun terjemahan boleh tampil berdua, salah
/// satu, atau tidak keduanya. Default semua terpilih.
class ShareCardElementPicker extends StatelessWidget {
  final bool watermark;
  final bool surahName;

  /// Kartu tilawah tidak punya blok ayat/terjemahan — biarkan `null` agar
  /// pilihannya tidak ditampilkan.
  final bool? arabic;
  final bool? translation;
  final ValueChanged<bool> onWatermarkChanged;
  final ValueChanged<bool> onSurahNameChanged;
  final ValueChanged<bool>? onArabicChanged;
  final ValueChanged<bool>? onTranslationChanged;

  /// Meta rencana — hanya kartu tilawah yang memilikinya.
  final bool? plan;
  final bool? day;
  final bool? streak;
  final ValueChanged<bool>? onPlanChanged;
  final ValueChanged<bool>? onDayChanged;
  final ValueChanged<bool>? onStreakChanged;

  const ShareCardElementPicker({
    super.key,
    required this.watermark,
    required this.surahName,
    this.arabic,
    this.translation,
    required this.onWatermarkChanged,
    required this.onSurahNameChanged,
    this.onArabicChanged,
    this.onTranslationChanged,
    this.plan,
    this.day,
    this.streak,
    this.onPlanChanged,
    this.onDayChanged,
    this.onStreakChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: QurafySpacing.space2,
      runSpacing: QurafySpacing.space2,
      children: [
        QfPill(label: 'Logo Qurafy', isSelected: true, onTap: () {}),
        QfPill(
          label: 'Nama surah',
          isSelected: surahName,
          onTap: () => onSurahNameChanged(!surahName),
        ),
        if (arabic != null && onArabicChanged != null)
          QfPill(
            label: 'Teks ayat',
            isSelected: arabic!,
            onTap: () => onArabicChanged!(!arabic!),
          ),
        if (translation != null && onTranslationChanged != null)
          QfPill(
            label: 'Terjemahan',
            isSelected: translation!,
            onTap: () => onTranslationChanged!(!translation!),
          ),
        if (plan != null && onPlanChanged != null)
          QfPill(
            label: 'Nama plan',
            isSelected: plan!,
            onTap: () => onPlanChanged!(!plan!),
          ),
        if (day != null && onDayChanged != null)
          QfPill(
            label: 'Hari',
            isSelected: day!,
            onTap: () => onDayChanged!(!day!),
          ),
        if (streak != null && onStreakChanged != null)
          QfPill(
            label: 'Streak',
            isSelected: streak!,
            onTap: () => onStreakChanged!(!streak!),
          ),
      ],
    );
  }
}

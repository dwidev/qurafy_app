import 'package:flutter/material.dart';

/// Slot banner di puncak dashboard: isi halaman di bawahnya terdorong turun
/// saat banner muncul dan naik lagi saat banner hilang.
///
/// Tinggi banner dan sisa padding status bar untuk konten dianimasikan dengan
/// satu controller yang sama, sehingga header di bawahnya bergerak mulus tanpa
/// lompatan saat padding status bar berpindah tangan.
class AnimatedTopBannerHost extends StatefulWidget {
  final bool visible;
  final Widget banner;
  final Widget child;
  final Duration duration;

  const AnimatedTopBannerHost({
    super.key,
    required this.visible,
    required this.banner,
    required this.child,
    this.duration = const Duration(milliseconds: 280),
  });

  @override
  State<AnimatedTopBannerHost> createState() => _AnimatedTopBannerHostState();
}

class _AnimatedTopBannerHostState extends State<AnimatedTopBannerHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  Widget? _banner;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _controller.value = widget.visible ? 1.0 : 0.0;
    if (widget.visible) _banner = widget.banner;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.duration;
  }

  @override
  void didUpdateWidget(covariant AnimatedTopBannerHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible) {
      _banner = widget.banner;
      _controller.forward();
      return;
    }
    if (_controller.value > 0.0) _controller.reverse();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;

    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final progress = _curve.value;
        final showsBanner = widget.visible || progress > 0.0;

        return Column(
          children: [
            if (showsBanner && _banner != null)
              ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: progress,
                  child: _banner,
                ),
              ),
            Expanded(
              child: MediaQuery(
                data: media.copyWith(
                  padding: media.padding.copyWith(
                    top: topInset * (1.0 - progress),
                  ),
                ),
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }
}

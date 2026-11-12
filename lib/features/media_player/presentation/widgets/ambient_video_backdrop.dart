import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Latar video bergerak untuk suara latar yang dipilih.
///
/// Controller dimiliki `AmbientMediaService`; widget hanya merender. Video
/// tampil segera setelah controller initialized — tidak menunggu status audio.
class AmbientVideoBackdrop extends StatefulWidget {
  final VideoPlayerController? controller;

  /// Seberapa kuat video terlihat di atas latar gradient.
  static const double opacity = 0.38;

  const AmbientVideoBackdrop({super.key, required this.controller});

  @override
  State<AmbientVideoBackdrop> createState() => _AmbientVideoBackdropState();
}

class _AmbientVideoBackdropState extends State<AmbientVideoBackdrop> {
  Size? _size;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(covariant AmbientVideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onValueChanged);
      _attach();
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onValueChanged);
    super.dispose();
  }

  void _attach() {
    final controller = widget.controller;
    if (controller == null) {
      _initialized = false;
      _size = null;
      return;
    }
    _initialized = controller.value.isInitialized;
    _size = controller.value.size;
    controller.addListener(_onValueChanged);
  }

  void _onValueChanged() {
    final value = widget.controller?.value;
    if (value == null) return;
    if (value.isInitialized == _initialized && value.size == _size) return;
    setState(() {
      _initialized = value.isInitialized;
      _size = value.size;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null || !_initialized) {
      return const SizedBox.shrink();
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }

    final size = _size;
    final width = (size != null && size.width > 0) ? size.width : 1920.0;
    final height = (size != null && size.height > 0) ? size.height : 1080.0;

    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Opacity(
            opacity: value * AmbientVideoBackdrop.opacity,
            child: Transform.scale(scale: 1.06 - 0.06 * value, child: child),
          );
        },
        child: SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: width,
              height: height,
              child: VideoPlayer(key: ValueKey(controller), controller),
            ),
          ),
        ),
      ),
    );
  }
}

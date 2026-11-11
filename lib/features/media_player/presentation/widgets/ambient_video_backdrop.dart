import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../domain/entities/ambient_media.dart';
import '../../domain/entities/ambient_sound.dart';

/// Latar video bergerak untuk suara latar yang dipilih.
///
/// Klip video dan audio per kategori ada di `ambientMediaCatalog`. Video
/// diputar tanpa suara, berulang, dan sengaja diredupkan lewat [opacity] supaya
/// tidak menyaingi teks.
class AmbientVideoBackdrop extends StatefulWidget {
  final AmbientSound ambient;

  /// Seberapa kuat video terlihat di atas latar gradient.
  static const double opacity = 0.38;

  const AmbientVideoBackdrop({super.key, required this.ambient});

  @override
  State<AmbientVideoBackdrop> createState() => _AmbientVideoBackdropState();
}

class _AmbientVideoBackdropState extends State<AmbientVideoBackdrop>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  String? _currentUrl;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !_isReady) return;
    if (state == AppLifecycleState.resumed) {
      controller.play();
    } else {
      controller.pause();
    }
  }

  @override
  void didUpdateWidget(covariant AmbientVideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ambient != widget.ambient) _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  void _sync() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final url = reduceMotion
        ? null
        : ambientMediaCatalog[widget.ambient]?.videoUrl;
    if (url == _currentUrl) return;
    _currentUrl = url;

    final previous = _controller;
    _controller = null;
    previous?.dispose();
    if (mounted) setState(() => _isReady = false);

    if (url == null) return;

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _controller = controller;
    controller.setLooping(true);
    controller.setVolume(0.0);
    controller
        .initialize()
        .then((_) {
          if (!mounted || _controller != controller) return;
          setState(() => _isReady = true);
          controller.play();
        })
        .catchError((Object error) {
          debugPrint('Video latar gagal dimuat: $error');
        });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (!_isReady || controller == null) return const SizedBox.shrink();

    final size = controller.value.size;
    if (size.width <= 0 || size.height <= 0) return const SizedBox.shrink();

    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 900),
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
              width: size.width,
              height: size.height,
              child: VideoPlayer(controller),
            ),
          ),
        ),
      ),
    );
  }
}

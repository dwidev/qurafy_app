import 'package:flutter/material.dart';

class QfQuranMarquee extends StatefulWidget {
  final List<String> verses;
  final double opacity;
  final int rowCount;

  const QfQuranMarquee({
    super.key,
    required this.verses,
    this.opacity = 0.08,
    this.rowCount = 6,
  });

  @override
  State<QfQuranMarquee> createState() => _QfQuranMarqueeState();
}

class _QfQuranMarqueeState extends State<QfQuranMarquee> {
  late final List<ScrollController> _controllers;
  final List<double> _speeds = [
    15.0,
    22.0,
    18.0,
    26.0,
    12.0,
    20.0,
  ]; // pixels per second
  bool _running = true;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.rowCount, (_) => ScrollController());
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScrolling());
  }

  void _startScrolling() {
    if (!mounted || !_running) return;

    void update(Duration time) {
      if (!mounted || !_running) return;

      for (int i = 0; i < widget.rowCount; i++) {
        if (_controllers[i].hasClients) {
          final maxScroll = _controllers[i].position.maxScrollExtent;
          final current = _controllers[i].offset;

          double speed = _speeds[i % _speeds.length];
          double next = current + (speed * 0.016); // ~60fps step

          if (next >= maxScroll) {
            next = 0.0;
          }
          _controllers[i].jumpTo(next);
        }
      }
      WidgetsBinding.instance.scheduleFrameCallback(update);
    }

    WidgetsBinding.instance.scheduleFrameCallback(update);
  }

  @override
  void dispose() {
    _running = false;
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: widget.opacity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.rowCount, (rowIndex) {
            return SizedBox(
              height: 52.0, // Tightly spaced rows (saling dekat)
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: ListView.builder(
                  controller: _controllers[rowIndex],
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final verse = widget.verses[index % widget.verses.length];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                      ), // closer padding
                      child: Center(
                        child: Text(
                          verse,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontSize:
                                34.0, // Larger font size for better visibility
                            fontWeight: FontWeight.bold,
                            fontFamily: 'KFGQPC Uthmanic Hafs',
                            fontFamilyFallback: [
                              'Amiri Quran',
                              'Scheherazade New',
                              'Noto Naskh Arabic',
                              'serif',
                            ],
                            height: 1.1,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../hifz_session_controller.dart';

/// Tombol mikrofon besar untuk langkah Rekam.
///
/// Keadaan merekam menampilkan cincin berdenyut halus; memproses menampilkan
/// spinner; hasil menampilkan centang. Tidak ada animasi yang menghukum.
class RecordButton extends StatefulWidget {
  final MicState state;
  final VoidCallback onTap;
  final double size;

  const RecordButton({
    super.key,
    required this.state,
    required this.onTap,
    this.size = 96.0,
  });

  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<RecordButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.state == MicState.recording) _pulse.repeat();
  }

  @override
  void didUpdateWidget(covariant RecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final recording = widget.state == MicState.recording;
    if (recording && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!recording && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.reset();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final recording = widget.state == MicState.recording;

    return Semantics(
      button: widget.state == MicState.idle || widget.state == MicState.error,
      label: _semanticLabel(context),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (recording)
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    final t = _pulse.value;
                    return Container(
                      width: widget.size * (1.0 + 0.5 * t),
                      height: widget.size * (1.0 + 0.5 * t),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.accent.withValues(alpha: 0.30 * (1 - t)),
                      ),
                    );
                  },
                ),
              _buildCore(context),
            ],
          ),
        ),
      ),
    );
  }

  String _semanticLabel(BuildContext context) {
    final l10n = context.l10n;
    return switch (widget.state) {
      MicState.idle => l10n.hifzMicIdle,
      MicState.recording => l10n.hifzMicRecording,
      MicState.processing => l10n.hifzMicProcessing,
      MicState.result => l10n.hifzMicResult,
      MicState.permissionDenied => l10n.hifzMicDenied,
      MicState.error => l10n.hifzMicError,
    };
  }

  Widget _buildCore(BuildContext context) {
    final colors = context.colors;

    final Color bg = switch (widget.state) {
      MicState.recording => colors.accent,
      MicState.result => colors.accentSoft,
      _ => colors.surface,
    };
    final Border border = switch (widget.state) {
      MicState.recording => Border.all(color: colors.accent, width: 1.0),
      MicState.idle => Border.all(color: colors.edge, width: 1.0),
      _ => Border.all(color: colors.edgeSoft, width: 1.0),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: widget.size * 0.72,
      height: widget.size * 0.72,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: border,
      ),
      child: _buildIcon(context),
    );
  }

  Widget _buildIcon(BuildContext context) {
    final colors = context.colors;

    switch (widget.state) {
      case MicState.recording:
        return Icon(
          LucideIcons.square,
          size: widget.size * 0.24,
          color: colors.onAccent,
        );
      case MicState.processing:
        return SizedBox(
          width: widget.size * 0.22,
          height: widget.size * 0.22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: colors.accent,
          ),
        );
      case MicState.result:
        return Icon(
          LucideIcons.check,
          size: widget.size * 0.24,
          color: colors.accent,
        );
      case MicState.permissionDenied:
      case MicState.error:
        return Icon(
          LucideIcons.micOff,
          size: widget.size * 0.24,
          color: colors.faint,
        );
      case MicState.idle:
        return Icon(
          LucideIcons.mic,
          size: widget.size * 0.26,
          color: colors.accent,
        );
    }
  }
}

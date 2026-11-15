import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/core/widgets/pickers/qf_reciter_grid.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';

/// Grid pemilih qari lengkap dengan pemutaran cuplikan audio per qari.
///
/// Memakai `QuranAudioPlayerService` yang sama dengan pemutar ayat, sehingga
/// cuplikan akan menghentikan audio ayat yang sedang berjalan.
class QfReciterPreviewGrid extends StatefulWidget {
  final List<Reciter> reciters;
  final int? selectedReciterId;
  final ValueChanged<Reciter> onSelected;

  /// Dipanggil tepat sebelum cuplikan mulai diputar, mis. untuk menjeda audio
  /// lain yang sedang berjalan.
  final VoidCallback? onSampleStarted;

  final EdgeInsetsGeometry padding;

  const QfReciterPreviewGrid({
    super.key,
    required this.reciters,
    required this.selectedReciterId,
    required this.onSelected,
    this.onSampleStarted,
    this.padding = const EdgeInsets.only(bottom: 24.0),
  });

  @override
  State<QfReciterPreviewGrid> createState() => _QfReciterPreviewGridState();
}

class _QfReciterPreviewGridState extends State<QfReciterPreviewGrid> {
  int? _playingReciterId;
  bool _isPlayingSample = false;
  late final QuranAudioPlayerService _audioService;
  StreamSubscription<PlayerState>? _playerStateSub;

  @override
  void initState() {
    super.initState();
    _audioService = getIt<QuranAudioPlayerService>();
    _playerStateSub = _audioService.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (mounted && _playingReciterId != null && _isPlayingSample) {
          setState(() {
            _playingReciterId = null;
            _isPlayingSample = false;
          });
        }
      } else if (state.playing &&
          (state.processingState == ProcessingState.ready ||
              state.processingState == ProcessingState.buffering)) {
        _isPlayingSample = true;
      }
    });
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _audioService.stop();
    super.dispose();
  }

  /// Menyalakan atau menghentikan cuplikan audio untuk qari yang dipilih.
  void _togglePlaySample(Reciter reciter) {
    if (_playingReciterId == reciter.id) {
      _isPlayingSample = false;
      _audioService.stop();
      setState(() {
        _playingReciterId = null;
      });
      return;
    }

    final sampleUrl = reciter.sampleAudioUrl;
    if (sampleUrl == null || sampleUrl.isEmpty) return;

    widget.onSampleStarted?.call();
    _isPlayingSample = false;
    setState(() {
      _playingReciterId = reciter.id;
    });
    _audioService.playSample(sampleUrl);
  }

  @override
  Widget build(BuildContext context) {
    return QfReciterGrid(
      reciters: widget.reciters,
      selectedReciterId: widget.selectedReciterId,
      previewingReciterId: _playingReciterId,
      onPreviewToggle: _togglePlaySample,
      onSelected: widget.onSelected,
      padding: widget.padding,
    );
  }
}

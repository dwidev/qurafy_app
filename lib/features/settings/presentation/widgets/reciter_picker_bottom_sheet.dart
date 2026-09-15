import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/services/audio/quran_audio_player_service.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_cubit.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/reciters/reciters_state.dart';

class ReciterPickerBottomSheet extends StatefulWidget {
  final int selectedReciterId;
  final ValueChanged<Reciter> onReciterSelected;

  const ReciterPickerBottomSheet({
    super.key,
    required this.selectedReciterId,
    required this.onReciterSelected,
  });

  static Future<void> show({
    required BuildContext context,
    required int selectedReciterId,
    required ValueChanged<Reciter> onReciterSelected,
  }) {
    final colors = context.colors;
    return showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) => BlocProvider(
        create: (_) => getIt<RecitersCubit>()..loadReciters(),
        child: ReciterPickerBottomSheet(
          selectedReciterId: selectedReciterId,
          onReciterSelected: onReciterSelected,
        ),
      ),
    );
  }

  @override
  State<ReciterPickerBottomSheet> createState() =>
      _ReciterPickerBottomSheetState();
}

class _ReciterPickerBottomSheetState extends State<ReciterPickerBottomSheet> {
  int? _playingReciterId;
  late final QuranAudioPlayerService _audioService;

  @override
  void initState() {
    super.initState();
    _audioService = getIt<QuranAudioPlayerService>();
  }

  @override
  void dispose() {
    _audioService.stop();
    super.dispose();
  }

  void _togglePlaySample(Reciter reciter) {
    if (_playingReciterId == reciter.id) {
      _audioService.stop();
      setState(() {
        _playingReciterId = null;
      });
    } else {
      final sampleUrl = reciter.sampleAudioUrl;
      if (sampleUrl != null && sampleUrl.isNotEmpty) {
        setState(() {
          _playingReciterId = reciter.id;
        });
        _audioService.playSample(sampleUrl);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Qari Murottal',
                        style: typography.heading.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.ink,
                          fontSize: 18.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dengarkan cuplikan murottal pilihan.',
                        style: typography.caption.copyWith(color: colors.muted),
                      ),
                    ],
                  ),
                ),
                if (_playingReciterId != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.volume2,
                          size: 14,
                          color: colors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Memutar...',
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 11.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: BlocBuilder<RecitersCubit, RecitersState>(
                builder: (context, state) {
                  if (state is RecitersLoading) {
                    return Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.accent,
                        ),
                      ),
                    );
                  }

                  if (state is RecitersError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            LucideIcons.alertCircle,
                            size: 36,
                            color: colors.muted,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.message,
                            style: typography.body.copyWith(
                              color: colors.muted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () {
                              context.read<RecitersCubit>().loadReciters();
                            },
                            icon: Icon(
                              LucideIcons.refreshCw,
                              size: 16,
                              color: colors.accent,
                            ),
                            label: Text(
                              'Coba Lagi',
                              style: typography.caption.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (state is RecitersLoaded) {
                    final reciters = state.reciters;

                    if (reciters.isEmpty) {
                      return Center(
                        child: Text(
                          'Daftar qari tidak tersedia.',
                          style: typography.body.copyWith(color: colors.muted),
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: reciters.length,
                      separatorBuilder: (context, index) =>
                          Divider(color: colors.edgeSoft, height: 1),
                      itemBuilder: (context, index) {
                        final reciter = reciters[index];
                        final isSelected =
                            widget.selectedReciterId == reciter.id;
                        final isPlaying = _playingReciterId == reciter.id;
                        final hasSampleAudio =
                            reciter.sampleAudioUrl != null &&
                            reciter.sampleAudioUrl!.isNotEmpty;

                        return InkWell(
                          onTap: () {
                            widget.onReciterSelected(reciter);
                            Navigator.of(context).pop();
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 8,
                            ),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: hasSampleAudio
                                      ? () => _togglePlaySample(reciter)
                                      : null,
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: isPlaying
                                          ? colors.accent
                                          : isSelected
                                          ? colors.accent.withValues(
                                              alpha: 0.12,
                                            )
                                          : colors.edgeSoft,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isPlaying
                                          ? LucideIcons.pause
                                          : hasSampleAudio
                                          ? LucideIcons.play
                                          : LucideIcons.mic,
                                      size: 18,
                                      color: isPlaying
                                          ? colors.surface
                                          : isSelected
                                          ? colors.accent
                                          : colors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        reciter.displayName,
                                        style: typography.body.copyWith(
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? colors.accent
                                              : colors.ink,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      if (reciter.style != null &&
                                          reciter.style!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          reciter.style!,
                                          style: typography.caption.copyWith(
                                            color: colors.muted,
                                            fontSize: 12.0,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: colors.accent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      LucideIcons.check,
                                      size: 14,
                                      color: colors.surface,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

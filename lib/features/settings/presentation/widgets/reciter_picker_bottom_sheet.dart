import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preferences_constants.dart';

class ReciterPickerBottomSheet extends StatefulWidget {
  final String selectedReciterId;
  final ValueChanged<String> onReciterSelected;

  const ReciterPickerBottomSheet({
    super.key,
    required this.selectedReciterId,
    required this.onReciterSelected,
  });

  static Future<void> show({
    required BuildContext context,
    required String selectedReciterId,
    required ValueChanged<String> onReciterSelected,
  }) {
    final colors = context.colors;
    return showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) => ReciterPickerBottomSheet(
        selectedReciterId: selectedReciterId,
        onReciterSelected: onReciterSelected,
      ),
    );
  }

  @override
  State<ReciterPickerBottomSheet> createState() =>
      _ReciterPickerBottomSheetState();
}

class _ReciterPickerBottomSheetState extends State<ReciterPickerBottomSheet> {
  String? _playingReciterId;

  void _togglePlaySample(String reciterId) {
    setState(() {
      if (_playingReciterId == reciterId) {
        _playingReciterId = null;
      } else {
        _playingReciterId = reciterId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final reciters = ReaderPreferencesConstants.availableReciters;

    return SafeArea(
      child: Padding(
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
                        'Dengarkan cuplikan suara qari sebelum memilih.',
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
                      color: colors.accentSoft.withValues(alpha: 0.15),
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
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: reciters.length,
                separatorBuilder: (context, index) =>
                    Divider(color: colors.edgeSoft, height: 1),
                itemBuilder: (context, index) {
                  final reciter = reciters[index];
                  final isSelected = reciter['id'] == widget.selectedReciterId;
                  final isPlaying = reciter['id'] == _playingReciterId;

                  return InkWell(
                    onTap: () {
                      widget.onReciterSelected(reciter['id']!);
                      Navigator.pop(context);
                    },
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.accentSoft.withValues(alpha: 0.08)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusMd,
                        ),
                      ),
                      child: Row(
                        children: [
                          // Play / Pause Sample Button
                          InkWell(
                            onTap: () => _togglePlaySample(reciter['id']!),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isPlaying
                                    ? colors.accent
                                    : colors.edgeSoft,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isPlaying
                                      ? colors.accent
                                      : colors.edge,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                isPlaying
                                    ? LucideIcons.pause
                                    : LucideIcons.play,
                                size: 16,
                                color: isPlaying ? colors.onAccent : colors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        reciter['name']!,
                                        style: typography.body.copyWith(
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? colors.accent
                                              : colors.ink,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${reciter['style']!} • ${reciter['sampleAyah']!}',
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isSelected)
                            Icon(
                              LucideIcons.circleCheck,
                              size: 20,
                              color: colors.accent,
                            )
                          else
                            Icon(
                              LucideIcons.circle,
                              size: 20,
                              color: colors.edge,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Baris pemilih qari murottal di dalam kartu form preferensi bacaan.
class AudioMurottalSection extends StatelessWidget {
  final String reciterName;
  final String? reciterStyle;
  final int? reciterId;
  final VoidCallback onSelectReciter;

  /// Saat `false`, qari hanya ditampilkan dan tidak bisa diganti. Dipakai
  /// preferensi yang dibuka dari dalam pembaca: ayat sudah dimuat dengan qari
  /// yang sedang aktif.
  final bool enabled;

  const AudioMurottalSection({
    super.key,
    required this.reciterName,
    this.reciterStyle,
    this.reciterId,
    required this.onSelectReciter,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: IgnorePointer(
        ignoring: !enabled,
        child: InkWell(
          onTap: onSelectReciter,
          borderRadius: BorderRadius.circular(12.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              children: [
                if (reciterId != null)
                  Container(
                    width: 40.0,
                    height: 40.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colors.accent.withValues(alpha: 0.65),
                          colors.edgeSoft,
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(1.5),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.surface,
                      ),
                      padding: const EdgeInsets.all(1.0),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/reciters/$reciterId.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: colors.edgeSoft,
                                alignment: Alignment.center,
                                child: Icon(
                                  LucideIcons.mic,
                                  size: 18.0,
                                  color: colors.muted,
                                ),
                              ),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 40.0,
                    height: 40.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.edgeSoft,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.mic,
                      size: 18.0,
                      color: colors.muted,
                    ),
                  ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.settingsMurottalReciter,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colors.ink,
                          fontSize: 14.0,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              reciterName,
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 12.0,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (reciterStyle != null &&
                              reciterStyle!.isNotEmpty) ...[
                            const SizedBox(width: 6.0),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.0,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.edgeSoft,
                                borderRadius: BorderRadius.circular(4.0),
                              ),
                              child: Text(
                                reciterStyle!,
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 10.0,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, size: 18.0, color: colors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

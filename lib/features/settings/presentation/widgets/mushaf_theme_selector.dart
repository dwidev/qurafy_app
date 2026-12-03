import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/mushaf_theme.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/core/widgets/reader/mushaf/mushaf_ornaments.dart';

/// Pemilih tema kertas mushaf: satu baris miniatur halaman 9:16 yang bisa
/// digeser ke samping.
///
/// Tiap kotak memakai warna asli temanya masing-masing — bukan warna tema yang
/// sedang aktif — supaya user bisa membandingkan sebelum memilih. Tema Pro
/// terkunci untuk pengguna gratis; ketukannya diteruskan ke [onLockedTap].
class MushafThemeSelector extends StatelessWidget {
  final String selectedId;
  final ValueChanged<String> onSelected;

  /// Status Pro pengguna. Saat `false`, tema bertanda [MushafTheme.pro]
  /// tampil terkunci.
  final bool isPro;

  /// Dipanggil saat tema terkunci diketuk (biasanya membuka paywall).
  final VoidCallback? onLockedTap;

  const MushafThemeSelector({
    super.key,
    required this.selectedId,
    required this.onSelected,
    this.isPro = false,
    this.onLockedTap,
  });

  static const double _tileWidth = 72.0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.hardEdge,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < mushafThemes.length; i++)
            Padding(
              padding: EdgeInsets.only(
                right: i == mushafThemes.length - 1
                    ? 0.0
                    : QurafySpacing.space3,
              ),
              child: _MushafThemeTile(
                theme: mushafThemes[i],
                width: _tileWidth,
                selected: mushafThemes[i].id == selectedId,
                locked: mushafThemes[i].pro && !isPro,
                onTap: () {
                  final theme = mushafThemes[i];
                  if (theme.pro && !isPro) {
                    onLockedTap?.call();
                    return;
                  }
                  onSelected(theme.id);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _MushafThemeTile extends StatelessWidget {
  final MushafTheme theme;
  final double width;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  const _MushafThemeTile({
    required this.theme,
    required this.width,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  String _localizedThemeLabel(BuildContext context, MushafTheme theme) {
    final l10n = context.l10n;
    return switch (theme.id) {
      'classic' => l10n.settingsMushafThemeClassic,
      'zaitun' => l10n.settingsMushafThemeOlive,
      'krem' => l10n.settingsMushafThemeCream,
      'gading' => l10n.settingsMushafThemeIvory,
      'sutra' => l10n.settingsMushafThemeSilk,
      'zamrud' => l10n.settingsMushafThemeEmerald,
      'marun' => l10n.settingsMushafThemeMaroon,
      'nila' => l10n.settingsMushafThemeIndigo,
      _ => theme.label,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final themeLabel = _localizedThemeLabel(context, theme);

    return Semantics(
      button: true,
      enabled: !locked,
      selected: selected,
      label: locked
          ? context.l10n.settingsMushafThemeProSemantic(themeLabel)
          : context.l10n.settingsMushafThemeSemantic(themeLabel),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 9 / 16,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(
                          color: selected ? colors.accent : colors.edge,
                          width: selected ? 1.6 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(7.5),
                        child: Opacity(
                          opacity: locked ? 0.55 : 1.0,
                          child: _MushafThemePagePreview(theme: theme),
                        ),
                      ),
                    ),
                    if (locked)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(4.0),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.lock,
                            size: 10.0,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    if (theme.pro && locked)
                      const Positioned(
                        top: 4.0,
                        right: 4.0,
                        child: QfProBadge(size: 7.0),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      themeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: selected ? colors.ink : colors.muted,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 3.0),
                    Icon(LucideIcons.check, size: 11.0, color: colors.accent),
                  ] else if (locked) ...[
                    const SizedBox(width: 3.0),
                    Icon(LucideIcons.lock, size: 10.0, color: colors.faint),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Miniatur satu halaman mushaf: kertas, bingkai, baris, dan roset ayat.
class _MushafThemePagePreview extends StatelessWidget {
  final MushafTheme theme;

  const _MushafThemePagePreview({required this.theme});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: theme.paper,
      child: Padding(
        padding: const EdgeInsets.all(3.0),
        child: CustomPaint(
          foregroundPainter: MushafPageFramePainter(
            color: theme.frame.withValues(alpha: 0.55),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7.0, 9.0, 7.0, 7.0),
            child: Column(
              children: [
                Container(
                  width: 20.0,
                  height: 1.2,
                  decoration: BoxDecoration(
                    color: theme.ink.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(1.0),
                  ),
                ),
                const SizedBox(height: 5.0),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final factor in const [1.0, 0.92, 1.0, 0.85, 0.95])
                        FractionallySizedBox(
                          widthFactor: factor,
                          child: Container(
                            height: 1.1,
                            decoration: BoxDecoration(
                              color: theme.ink.withValues(alpha: 0.30),
                              borderRadius: BorderRadius.circular(1.0),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 5.0),
                CustomPaint(
                  size: const Size(9.0, 9.0),
                  painter: AyahRosettePainter(
                    fillColor: theme.frame.withValues(alpha: 0.20),
                    borderColor: theme.frame.withValues(alpha: 0.65),
                    innerRingColor: theme.frame.withValues(alpha: 0.35),
                    dotColor: theme.frame,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

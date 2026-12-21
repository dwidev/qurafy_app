import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/ramadan_progress_profile.dart';
import '../state/ramadan_ui_controller.dart';
import '../widgets/ramadan_ornaments.dart';
import '../widgets/ramadan_status_view.dart';

/// Gaya visual pratinjau kartu cerita 9:16 Mode Ramadan.
enum _RamadanShareStyle { emeraldNight, warmCream }

/// Layar Pratinjau Kartu Bagikan 9:16 Mode Ramadan (`/ramadan/share`).
///
/// Menampilkan pratinjau kartu vertikal bernuansa Ramadan ("Aku genap X juz ·
/// Hari ke-N Ramadan 1448 H") tanpa integrasi layanan berbagi terlebih dahulu.
///
/// TODO(ramadan-share): Hubungkan tombol bagikan dengan layanan render gambar
/// dan share sheet (`share_plus` / `gal`) pada tahap integrasi.
class RamadanSharePreviewPage extends StatefulWidget {
  final RamadanUiController? controller;

  const RamadanSharePreviewPage({super.key, this.controller});

  @override
  State<RamadanSharePreviewPage> createState() =>
      _RamadanSharePreviewPageState();
}

class _RamadanSharePreviewPageState extends State<RamadanSharePreviewPage> {
  _RamadanShareStyle _style = _RamadanShareStyle.emeraldNight;

  RamadanUiController get _controller =>
      widget.controller ?? RamadanUiController.instance;

  /// Menampilkan pesan singkat bahwa layar ini masih pratinjau UI saja.
  void _onPreviewShareTap() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.ramadanSharePreviewNotice)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = isDark ? colors.edge : colors.edgeSoft;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          l10n.ramadanShareTitle,
          style: typography.heading.copyWith(
            fontSize: 17.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.status != RamadanViewStatus.ready) {
            return RamadanStatusView(
              status: _controller.status,
              onRetry: _controller.retry,
            );
          }

          final profile = _controller.profile;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space3,
                QurafySpacing.space4,
                QurafySpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Wrap(
                    spacing: QurafySpacing.space2,
                    runSpacing: QurafySpacing.space2,
                    alignment: WrapAlignment.center,
                    children: [
                      ChoiceChip(
                        key: const ValueKey('ramadan_share_style_night'),
                        label: Text(l10n.ramadanShareStyleNight),
                        selected: _style == _RamadanShareStyle.emeraldNight,
                        onSelected: (_) => setState(
                          () => _style = _RamadanShareStyle.emeraldNight,
                        ),
                      ),
                      ChoiceChip(
                        key: const ValueKey('ramadan_share_style_cream'),
                        label: Text(l10n.ramadanShareStyleCream),
                        selected: _style == _RamadanShareStyle.warmCream,
                        onSelected: (_) => setState(
                          () => _style = _RamadanShareStyle.warmCream,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 276.0),
                    child: AspectRatio(
                      aspectRatio: 9.0 / 16.0,
                      child: _RamadanStoryCardCanvas(
                        profile: profile,
                        style: _style,
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  QfButton(
                    key: const ValueKey('ramadan_share_preview_button'),
                    onPressed: _onPreviewShareTap,
                    variant: QfButtonVariant.primary,
                    size: QfButtonSize.lg,
                    expand: true,
                    icon: LucideIcons.share2,
                    label: l10n.ramadanSharePreviewAction,
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  QfSurfaceCard(
                    padding: QurafySpacing.all3,
                    border: Border.all(color: hairline, width: 1.0),
                    shadow: const [],
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(LucideIcons.info, size: 16.0, color: colors.muted),
                        const SizedBox(width: QurafySpacing.space2),
                        Expanded(
                          child: Text(
                            l10n.ramadanSharePreviewNotice,
                            style: typography.caption.copyWith(
                              fontSize: 12.0,
                              color: colors.muted,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Kanvas kartu cerita 9:16 Mode Ramadan bergaya datar dengan lengkungan
/// mihrab hairline, [RamadanBrandMark] minimal, dan teks progres skalabel.
class _RamadanStoryCardCanvas extends StatelessWidget {
  final RamadanProgressProfile profile;
  final _RamadanShareStyle style;

  const _RamadanStoryCardCanvas({required this.profile, required this.style});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);
    final isNight = style == _RamadanShareStyle.emeraldNight;

    final backgroundColor = isNight
        ? const Color(0xFF0F3D2E)
        : const Color(0xFFFAF7F0);
    final primaryText = isNight
        ? const Color(0xFFF4EFE4)
        : const Color(0xFF14211C);
    final secondaryText = isNight
        ? const Color(0xFFF4EFE4).withValues(alpha: 0.78)
        : const Color(0xFF54645C);
    final borderColor = isNight
        ? const Color(0xFFC6A15B).withValues(alpha: 0.30)
        : ornament.goldBorder;
    final accentColor = isNight
        ? const Color(0xFFC6A15B)
        : const Color(0xFF0F3D2E);
    final goldColor = isNight
        ? const Color(0xFFC6A15B)
        : const Color(0xFFB08A45);

    return Container(
      key: const ValueKey('ramadan_share_card_9_16'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16.0,
            offset: const Offset(0.0, 6.0),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RamadanHeroOrnamentBackground(onDarkSurface: isNight),
          ),
          Padding(
            padding: const EdgeInsets.all(22.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'Qurafy',
                      style: typography.fontVoice.copyWith(
                        fontSize: 18.0,
                        fontWeight: FontWeight.w500,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    RamadanBrandMark(
                      size: 13.0,
                      crescentColor: goldColor,
                      starColor: primaryText,
                    ),
                  ],
                ),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.ramadanShareCardSubheadline(profile.currentDay),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: typography.caption.copyWith(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 10.0),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.ramadanShareCardHeadline(profile.completedJuz),
                          style: typography.fontVoice.copyWith(
                            fontSize: 28.0,
                            fontWeight: FontWeight.w500,
                            color: primaryText,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        '${l10n.ramadanPagesProgress(profile.completedPages)} · ${l10n.ramadanStreakDays(profile.streakDays)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.copyWith(
                          fontSize: 12.0,
                          color: secondaryText,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14.0),
                      QfProgressBar(
                        value: profile.progressRatio,
                        height: 6.0,
                        backgroundColor: primaryText.withValues(alpha: 0.14),
                        gradient: LinearGradient(
                          colors: [accentColor, accentColor],
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  l10n.ramadanShareCardFooter,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    fontSize: 11.0,
                    color: secondaryText,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

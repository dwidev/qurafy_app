import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_paywall_bottom_sheet.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../domain/constants/share_card_pro_catalog.dart';
import '../bloc/share_card_tool_settings_cubit.dart';
import '../bloc/share_card_tool_settings_state.dart';
import '../widgets/actions/share_card_actions_sheet.dart';
import '../widgets/cards/share_card_preview.dart';
import '../widgets/controls/share_card_backdrop_picker.dart';
import '../widgets/controls/share_card_backdrop_slider.dart';
import '../widgets/controls/share_card_color_picker.dart';
import '../widgets/controls/share_card_corners_picker.dart';
import '../widgets/controls/share_card_element_picker.dart';
import '../widgets/controls/share_card_font_picker.dart';
import '../widgets/controls/share_card_ratio_picker.dart';
import '../widgets/controls/share_card_section_label.dart';
import '../widgets/controls/share_card_tool_bar.dart';
import '../widgets/controls/share_card_tool_id.dart';
import '../widgets/controls/share_card_tool_panel.dart';
import '../share_card_data.dart';
import '../share_card_labels.dart';
import '../share_card_pro_access.dart';
import '../widgets/stage/share_card_alpha_backdrop.dart';
import '../widgets/stage/share_card_card_frame.dart';
import '../widgets/stage/share_card_page_dots.dart';

/// Layar kartu bagikan **ayat** — pratinjau penuh, alat di bar bawah.
///
/// Kartu hasil tilawah punya layarnya sendiri ([ShareCardSessionPage]) karena
/// susunan dan pilihan gayanya berbeda; bahan UI-nya tetap dipakai bersama.
class ShareCardPage extends StatelessWidget {
  final ShareCardVerseData? data;

  const ShareCardPage({super.key, this.data});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<ShareCardToolSettingsCubit>(),
    child: _ShareCardView(data: data ?? shareCardDemoVerse(context.l10n)),
  );
}

class _ShareCardView extends StatefulWidget {
  final ShareCardVerseData data;

  const _ShareCardView({required this.data});

  @override
  State<_ShareCardView> createState() => _ShareCardViewState();
}

class _ShareCardViewState extends State<_ShareCardView> {
  static const double _stagePadding = QurafySpacing.space4;
  static const Duration _sheetMotion = Duration(milliseconds: 260);
  static const double _sheetMaxSize = 0.5;

  late final ShareCardVerseData _data = widget.data;
  late final PageController _pageController = PageController();
  late final List<GlobalKey> _cardKeys = List.generate(
    ShareCardProCatalog.orderedStyles.length,
    (_) => GlobalKey(),
  );
  final GlobalKey _panelContentKey = GlobalKey();
  double _panelHeight = 0.0;
  ShareCardToolId? _activeTool;

  ShareCardToolSettings get _settings =>
      context.read<ShareCardToolSettingsCubit>().state;

  ShareCardToolSettingsCubit get _cubit =>
      context.read<ShareCardToolSettingsCubit>();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  double _closedSheetHeight(BuildContext context) =>
      kShareCardToolBarHeight + MediaQuery.paddingOf(context).bottom;

  /// Tinggi panel mengikuti isinya, dibatasi agar kartu tetap terlihat.
  void _refreshPanelHeight(double closedHeight, double maxHeight) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _activeTool == null) return;
      final box =
          _panelContentKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final target = math.min(maxHeight, closedHeight + box.size.height);
      if ((_panelHeight - target).abs() > 0.5) {
        setState(() => _panelHeight = target);
      }
    });
  }

  /// Gaya Pro boleh dilihat, tapi tidak boleh dibagikan oleh user Free.
  Future<void> _openActions() {
    final index = _settings.styleIndex;
    final isInRange =
        index >= 0 && index < ShareCardProCatalog.orderedStyles.length;
    final lockStyle =
        isInRange &&
        ShareCardProCatalog.locksStyle(
          ShareCardProCatalog.orderedStyles[index],
          isPro: ShareCardProAccess.read(context),
        );

    if (lockStyle) {
      return QfPaywallBottomSheet.show(context: context);
    }

    return ShareCardActionsSheet.show(
      context,
      data: _data,
      cardKey: _cardKeys[index],
    );
  }

  void _toggleTool(ShareCardToolId tool) {
    final opening = _activeTool != tool;
    setState(() {
      _activeTool = opening ? tool : null;
      if (!opening) _panelHeight = _closedSheetHeight(context);
    });
  }

  String get _activeToolTitle => switch (_activeTool) {
    ShareCardToolId.ratio => context.l10n.shareCardToolRatioTitle,
    ShareCardToolId.font => context.l10n.shareCardToolFontTitle,
    ShareCardToolId.ink => context.l10n.shareCardToolInkTitle,
    ShareCardToolId.elements => context.l10n.shareCardToolElementsTitle,
    ShareCardToolId.backdrop => context.l10n.shareCardToolBackdropTitle,
    ShareCardToolId.corners => context.l10n.shareCardToolCornersTitle,
    null => '',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    context.watch<ShareCardToolSettingsCubit>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.surface,
        title: Text(
          context.l10n.shareCardPageTitleVerse,
          style: typography.heading.copyWith(fontSize: 17.0),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: context.l10n.shareCardShareTooltip,
            icon: const Icon(LucideIcons.share2),
            onPressed: _openActions,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final tool = _activeTool;
          final closedHeight = _closedSheetHeight(context);
          final maxHeight = constraints.maxHeight * _sheetMaxSize;
          final sheetHeight = tool == null
              ? closedHeight
              : _panelHeight.clamp(closedHeight, maxHeight);
          if (tool != null) _refreshPanelHeight(closedHeight, maxHeight);

          return Stack(
            children: [
              Positioned.fill(
                child: AnimatedPadding(
                  duration: _sheetMotion,
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.only(bottom: sheetHeight),
                  child: Column(
                    children: [
                      Expanded(child: _buildStage()),
                      ShareCardPageDots(
                        count: ShareCardProCatalog.orderedStyles.length,
                        currentIndex: _settings.styleIndex,
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: AnimatedContainer(
                  duration: _sheetMotion,
                  curve: Curves.easeOutCubic,
                  height: sheetHeight,
                  clipBehavior: Clip.hardEdge,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(top: BorderSide(color: colors.edgeSoft)),
                  ),
                  child: SafeArea(top: false, child: _buildSheet(tool)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSheet(ShareCardToolId? tool) {
    return Column(
      children: [
        _buildToolBar(),
        Expanded(
          child: tool == null
              ? const SizedBox(width: double.infinity)
              : NotificationListener<ScrollNotification>(
                  onNotification: _handlePanelScroll,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ShareCardToolPanel(
                      key: _panelContentKey,
                      title: _activeToolTitle,
                      onClose: () => _toggleTool(tool),
                      child: _buildToolContent(tool),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  /// Tarik ke bawah saat isi sudah di puncak → tutup panel, termasuk saat
  /// isi pendek tidak punya jarak gulir.
  bool _handlePanelScroll(ScrollNotification notification) {
    if (notification.depth != 0 || _activeTool == null) return false;
    final DragUpdateDetails? details = switch (notification) {
      ScrollUpdateNotification(:final dragDetails) => dragDetails,
      OverscrollNotification(:final dragDetails) => dragDetails,
      _ => null,
    };
    if (details != null &&
        details.delta.dy > 0.0 &&
        notification.metrics.pixels <= 0.0) {
      _toggleTool(_activeTool!);
    }
    return false;
  }

  Widget _buildToolBar() {
    return ShareCardToolBar(
      tools: [
        ShareCardTool(
          icon: LucideIcons.crop,
          label: context.l10n.shareCardToolRatio,
          active: _activeTool == ShareCardToolId.ratio,
          onTap: () => _toggleTool(ShareCardToolId.ratio),
        ),
        ShareCardTool(
          icon: LucideIcons.type,
          label: context.l10n.shareCardToolFont,
          active: _activeTool == ShareCardToolId.font,
          onTap: () => _toggleTool(ShareCardToolId.font),
        ),
        ShareCardTool(
          icon: LucideIcons.eyeOff,
          label: context.l10n.shareCardToolElements,
          active: _activeTool == ShareCardToolId.elements,
          onTap: () => _toggleTool(ShareCardToolId.elements),
        ),
        ShareCardTool(
          icon: LucideIcons.image,
          label: context.l10n.shareCardToolBackdrop,
          active: _activeTool == ShareCardToolId.backdrop,
          onTap: () => _toggleTool(ShareCardToolId.backdrop),
        ),
        ShareCardTool(
          icon: LucideIcons.squareRoundCorner,
          label: context.l10n.shareCardToolCorners,
          active: _activeTool == ShareCardToolId.corners,
          onTap: () => _toggleTool(ShareCardToolId.corners),
        ),
      ],
    );
  }

  Widget _buildToolContent(ShareCardToolId tool) => switch (tool) {
    ShareCardToolId.ratio => ShareCardRatioPicker(
      selected: _settings.ratio,
      onChanged: _cubit.setRatio,
    ),
    ShareCardToolId.font => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShareCardSectionLabel(text: context.l10n.shareCardFontTypeLabel),
        const SizedBox(height: QurafySpacing.space2),
        ShareCardFontPicker(
          selected: _settings.font,
          onChanged: _cubit.setFont,
        ),
        const SizedBox(height: QurafySpacing.space2),
        ShareCardBackdropSlider(
          label: context.l10n.shareCardFontSizeLabel,
          value: _settings.fontScale,
          min: 0.8,
          max: 1.6,
          valueLabel: '${(_settings.fontScale * 100).round()}%',
          onChanged: _cubit.setFontScale,
        ),
        const SizedBox(height: QurafySpacing.space3),
        ShareCardSectionLabel(
          text: context.l10n.shareCardInkLabel,
          value: _settings.textColor == null
              ? context.l10n.shareCardAuto
              : null,
        ),
        const SizedBox(height: QurafySpacing.space2),
        ShareCardColorPicker(
          value: _settings.textColor,
          onChanged: _cubit.setTextColor,
        ),
      ],
    ),
    ShareCardToolId.ink => ShareCardColorPicker(
      value: _settings.textColor,
      onChanged: _cubit.setTextColor,
    ),
    ShareCardToolId.elements => ShareCardElementPicker(
      watermark: _settings.showWatermark,
      surahName: _settings.showSurahName,
      arabic: _settings.showArabic,
      translation: _settings.showTranslation,
      onWatermarkChanged: (value) => _cubit.setWatermark(show: value),
      onSurahNameChanged: (value) => _cubit.setSurahName(show: value),
      onArabicChanged: (value) => _cubit.setArabic(show: value),
      onTranslationChanged: (value) => _cubit.setTranslation(show: value),
    ),
    ShareCardToolId.backdrop => ShareCardBackdropPicker(
      selected: _settings.backdrop,
      onChanged: _cubit.setBackdrop,
      gradient: _settings.gradient,
      onGradientChanged: _cubit.setGradient,
      opacity: _settings.backdropOpacity,
      onOpacityChanged: _cubit.setBackdropOpacity,
      blur: _settings.backdropBlur,
      onBlurChanged: _cubit.setBackdropBlur,
      gradientOpacity: _settings.gradientOpacity,
      onGradientOpacityChanged: _cubit.setGradientOpacity,
      glow: _settings.glow,
      onGlowChanged: _cubit.setGlow,
      transparent: _settings.transparent,
      onTransparentChanged: (value) =>
          _cubit.setTransparent(transparent: value),
    ),
    ShareCardToolId.corners => ShareCardCornersPicker(
      selected: _settings.corners,
      onChanged: _cubit.setCorners,
    ),
  };

  /// Pratinjau seukuran layar: kartu diskalakan agar seluruh isinya terlihat.
  Widget _buildStage() {
    return GestureDetector(
      onTap: _closeActiveTool,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = math.max(
            constraints.maxWidth - _stagePadding * 2,
            1.0,
          );
          final maxHeight = math.max(
            constraints.maxHeight - _stagePadding * 2,
            1.0,
          );
          final cardWidth = math.min(
            maxWidth,
            maxHeight * _settings.ratio.aspectRatio,
          );
          final cardHeight = cardWidth / _settings.ratio.aspectRatio;
          final cardRadius =
              _settings.corners.canvasRadius *
              cardWidth /
              _settings.ratio.baseWidth;

          return PageView.builder(
            controller: _pageController,
            onPageChanged: _cubit.setStyleIndex,
            itemCount: ShareCardProCatalog.orderedStyles.length,
            itemBuilder: (context, index) {
              final style = ShareCardProCatalog.orderedStyles[index];
              final isLocked = ShareCardProCatalog.locksStyle(
                style,
                isPro: ShareCardProAccess.watch(context),
              );

              return Center(
                child: ShareCardCardFrame(
                  width: cardWidth,
                  height: cardHeight,
                  radius: cardRadius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_settings.transparent)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(cardRadius),
                          child: const ShareCardAlphaBackdrop(),
                        ),
                      RepaintBoundary(
                        key: _cardKeys[index],
                        child: ShareCardPreview(
                          style: style,
                          subject: ShareCardSubject.verse,
                          data: _data,
                          settings: _settings,
                        ),
                      ),
                      if (isLocked)
                        Positioned(
                          top: 10.0,
                          right: 10.0,
                          child: const QfProBadge(size: 10.0),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _closeActiveTool() {
    final tool = _activeTool;
    if (tool != null) _toggleTool(tool);
  }
}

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
import '../widgets/controls/share_card_color_picker.dart';
import '../widgets/controls/share_card_corners_picker.dart';
import '../widgets/controls/share_card_element_picker.dart';
import '../widgets/controls/share_card_ratio_picker.dart';
import '../widgets/controls/share_card_tool_bar.dart';
import '../widgets/controls/share_card_tool_id.dart';
import '../widgets/controls/share_card_tool_panel.dart';
import '../share_card_data.dart';
import '../share_card_pro_access.dart';
import '../widgets/stage/share_card_alpha_backdrop.dart';
import '../widgets/stage/share_card_card_frame.dart';
import '../widgets/stage/share_card_page_dots.dart';

/// Layar kartu bagikan untuk **hasil tilawah**.
///
/// Sengaja dipisah dari [ShareCardPage] (kartu ayat): susunan kartunya berbeda,
/// pilihan gayanya berbeda (lima susunan capaian), dan alat yang relevan pun
/// lebih sedikit. Yang sama hanya bahan UI-nya — bar alat dan panel setelan
/// dipakai bersama lewat `widgets/controls/`.
class ShareCardSessionPage extends StatelessWidget {
  final ShareCardSessionData data;

  const ShareCardSessionPage({super.key, required this.data});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<ShareCardToolSettingsCubit>(),
    child: _ShareCardSessionView(data: data),
  );
}

class _ShareCardSessionView extends StatefulWidget {
  final ShareCardSessionData data;

  const _ShareCardSessionView({required this.data});

  @override
  State<_ShareCardSessionView> createState() => _ShareCardSessionViewState();
}

class _ShareCardSessionViewState extends State<_ShareCardSessionView> {
  static const double _stagePadding = QurafySpacing.space4;
  static const Duration _sheetMotion = Duration(milliseconds: 260);
  static const double _sheetMaxSize = 0.5;

  late final PageController _pageController = PageController();
  late final List<GlobalKey> _cardKeys = List.generate(
    ShareCardProCatalog.orderedSessionStyles.length,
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

  /// Susunan Pro boleh dilihat, tapi tidak boleh dibagikan oleh user Free.
  Future<void> _openActions() {
    final index = _settings.styleIndex;
    if (index >= 0 &&
        index < ShareCardProCatalog.orderedSessionStyles.length &&
        ShareCardProCatalog.locksSessionStyle(
          ShareCardProCatalog.orderedSessionStyles[index],
          isPro: ShareCardProAccess.read(context),
        )) {
      return QfPaywallBottomSheet.show(context: context);
    }
    return ShareCardActionsSheet.show(
      context,
      data: widget.data,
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
          context.l10n.shareCardPageTitleSession,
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
                        count: ShareCardProCatalog.orderedSessionStyles.length,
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
          icon: LucideIcons.palette,
          label: context.l10n.shareCardToolInk,
          active: _activeTool == ShareCardToolId.ink,
          onTap: () => _toggleTool(ShareCardToolId.ink),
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
    ShareCardToolId.font => const SizedBox.shrink(),
    ShareCardToolId.ink => ShareCardColorPicker(
      value: _settings.textColor,
      onChanged: _cubit.setTextColor,
    ),
    ShareCardToolId.elements => ShareCardElementPicker(
      watermark: _settings.showWatermark,
      surahName: _settings.showSurahName,
      onWatermarkChanged: (value) => _cubit.setWatermark(show: value),
      onSurahNameChanged: (value) => _cubit.setSurahName(show: value),
      plan: _settings.showPlan,
      day: _settings.showDay,
      streak: _settings.showStreak,
      onPlanChanged: (value) => _cubit.setPlan(show: value),
      onDayChanged: (value) => _cubit.setDay(show: value),
      onStreakChanged: (value) => _cubit.setStreak(show: value),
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
            itemCount: ShareCardProCatalog.orderedSessionStyles.length,
            itemBuilder: (context, index) {
              final sessionStyle =
                  ShareCardProCatalog.orderedSessionStyles[index];
              final isLocked = ShareCardProCatalog.locksSessionStyle(
                sessionStyle,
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
                          style: ShareCardStyle.kertas,
                          sessionStyle: sessionStyle,
                          subject: ShareCardSubject.session,
                          data: widget.data,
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

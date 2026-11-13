import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../widgets/cards/share_card_preview.dart';
import '../widgets/controls/share_card_backdrop_picker.dart';
import '../widgets/controls/share_card_color_picker.dart';
import '../widgets/controls/share_card_element_picker.dart';
import '../widgets/controls/share_card_font_picker.dart';
import '../widgets/controls/share_card_ratio_picker.dart';
import '../widgets/controls/share_card_tool_bar.dart';
import '../widgets/controls/share_card_tool_id.dart';
import '../widgets/controls/share_card_tool_panel.dart';
import '../share_card_data.dart';
import '../widgets/stage/share_card_card_frame.dart';
import '../widgets/stage/share_card_page_dots.dart';

/// Layar kartu bagikan **ayat** — pratinjau penuh, alat di bar bawah.
///
/// Kartu hasil tilawah punya layarnya sendiri ([ShareCardSessionPage]) karena
/// susunan dan pilihan gayanya berbeda; bahan UI-nya tetap dipakai bersama.
class ShareCardPage extends StatefulWidget {
  final ShareCardVerseData? data;

  const ShareCardPage({super.key, this.data});

  @override
  State<ShareCardPage> createState() => _ShareCardPageState();
}

class _ShareCardPageState extends State<ShareCardPage> {
  static const double _stagePadding = QurafySpacing.space4;
  static const Duration _sheetMotion = Duration(milliseconds: 260);
  static const double _sheetMaxSize = 0.5;

  late final ShareCardVerseData _data = widget.data ?? kDemoShareCardVerse;
  late final PageController _pageController = PageController();
  final GlobalKey _panelContentKey = GlobalKey();
  double _panelHeight = 0.0;
  ShareCardBackdrop _backdrop = ShareCardBackdrop.none;
  ShareCardRatio _ratio = ShareCardRatio.story;
  ShareCardFont _font = ShareCardFont.uthmanic;
  double _backdropOpacity = 0.55;
  double _backdropBlur = 0.0;
  double _gradientOpacity = 0.5;
  double _glow = 0.0;
  ShareCardGradient? _gradient;
  int _styleIndex = 0;
  Color? _textColor;
  bool _showWatermark = true;
  bool _showSurahName = true;
  bool _showArabic = true;
  bool _showTranslation = true;
  ShareCardToolId? _activeTool;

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

  void _showSaveToast() {
    QfMiniToast.show(
      context,
      'Render kartu disambungkan setelah data siap',
      icon: LucideIcons.download,
    );
  }

  /// Masih berbagi teks, bukan gambar — menjaga aksi "Bagikan" tetap berguna
  /// sampai render kartu ke PNG disambungkan.
  Future<void> _shareText() async {
    await SharePlus.instance.share(
      ShareParams(text: _data.shareText, subject: _data.sourceLabel),
    );
  }

  void _toggleTool(ShareCardToolId tool) {
    final opening = _activeTool != tool;
    setState(() {
      _activeTool = opening ? tool : null;
      if (!opening) _panelHeight = _closedSheetHeight(context);
    });
  }

  void _selectBackdrop(ShareCardBackdrop backdrop) {
    setState(() => _backdrop = backdrop);
  }

  String get _activeToolTitle => switch (_activeTool) {
    ShareCardToolId.ratio => 'Rasio kartu',
    ShareCardToolId.font => 'Font ayat',
    ShareCardToolId.ink => 'Warna huruf',
    ShareCardToolId.elements => 'Elemen kartu',
    ShareCardToolId.backdrop => 'Latar kartu',
    null => '',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.surface,
        title: Text(
          'Bagikan kartu',
          style: typography.heading.copyWith(fontSize: 17.0),
        ),
        centerTitle: false,
        actions: [
          PopupMenuButton<VoidCallback>(
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _shareText,
                child: Row(
                  children: [
                    const Icon(LucideIcons.share2, size: 18.0),
                    const SizedBox(width: QurafySpacing.space3),
                    const Text('Bagikan teks'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: _showSaveToast,
                child: Row(
                  children: [
                    const Icon(LucideIcons.download, size: 18.0),
                    const SizedBox(width: QurafySpacing.space3),
                    const Text('Simpan gambar'),
                  ],
                ),
              ),
            ],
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
                        count: ShareCardStyle.values.length,
                        currentIndex: _styleIndex,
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
          label: 'Rasio',
          active: _activeTool == ShareCardToolId.ratio,
          onTap: () => _toggleTool(ShareCardToolId.ratio),
        ),
        ShareCardTool(
          icon: LucideIcons.type,
          label: 'Font',
          active: _activeTool == ShareCardToolId.font,
          onTap: () => _toggleTool(ShareCardToolId.font),
        ),
        ShareCardTool(
          icon: LucideIcons.palette,
          label: 'Warna',
          active: _activeTool == ShareCardToolId.ink,
          onTap: () => _toggleTool(ShareCardToolId.ink),
        ),
        ShareCardTool(
          icon: LucideIcons.eyeOff,
          label: 'Elemen',
          active: _activeTool == ShareCardToolId.elements,
          onTap: () => _toggleTool(ShareCardToolId.elements),
        ),
        ShareCardTool(
          icon: LucideIcons.image,
          label: 'Latar',
          active: _activeTool == ShareCardToolId.backdrop,
          onTap: () => _toggleTool(ShareCardToolId.backdrop),
        ),
      ],
    );
  }

  Widget _buildToolContent(ShareCardToolId tool) => switch (tool) {
    ShareCardToolId.ratio => ShareCardRatioPicker(
      selected: _ratio,
      onChanged: (ratio) => setState(() => _ratio = ratio),
    ),
    ShareCardToolId.font => ShareCardFontPicker(
      selected: _font,
      onChanged: (font) => setState(() => _font = font),
    ),
    ShareCardToolId.ink => ShareCardColorPicker(
      value: _textColor,
      onChanged: (color) => setState(() => _textColor = color),
    ),
    ShareCardToolId.elements => ShareCardElementPicker(
      watermark: _showWatermark,
      surahName: _showSurahName,
      arabic: _showArabic,
      translation: _showTranslation,
      onWatermarkChanged: (value) => setState(() => _showWatermark = value),
      onSurahNameChanged: (value) => setState(() => _showSurahName = value),
      onArabicChanged: (value) => setState(() {
        _showArabic = value;
        // Ayat & terjemahan tidak boleh hilang berdua: menyembunyikan
        // satu otomatis memunculkan yang lain.
        if (!value) _showTranslation = true;
      }),
      onTranslationChanged: (value) => setState(() {
        _showTranslation = value;
        if (!value) _showArabic = true;
      }),
    ),
    ShareCardToolId.backdrop => ShareCardBackdropPicker(
      selected: _backdrop,
      onChanged: _selectBackdrop,
      gradient: _gradient,
      onGradientChanged: (gradient) => setState(() => _gradient = gradient),
      opacity: _backdropOpacity,
      onOpacityChanged: (value) => setState(() => _backdropOpacity = value),
      blur: _backdropBlur,
      onBlurChanged: (value) => setState(() => _backdropBlur = value),
      gradientOpacity: _gradientOpacity,
      onGradientOpacityChanged: (value) =>
          setState(() => _gradientOpacity = value),
      glow: _glow,
      onGlowChanged: (value) => setState(() => _glow = value),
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
          final cardWidth = math.min(maxWidth, maxHeight * _ratio.aspectRatio);
          final cardHeight = cardWidth / _ratio.aspectRatio;

          return PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _styleIndex = index),
            itemCount: ShareCardStyle.values.length,
            itemBuilder: (context, index) => Center(
              child: ShareCardCardFrame(
                width: cardWidth,
                height: cardHeight,
                radius: 18.0 * cardWidth / _ratio.baseWidth,
                child: ShareCardPreview(
                  style: ShareCardStyle.values[index],
                  subject: ShareCardSubject.verse,
                  data: _data,
                  backdrop: _backdrop,
                  backdropOpacity: _backdropOpacity,
                  backdropBlur: _backdropBlur,
                  gradient: _gradient,
                  gradientOpacity: _gradientOpacity,
                  glow: _glow,
                  ratio: _ratio,
                  font: _font,
                  textColor: _textColor,
                  showWatermark: _showWatermark,
                  showSurahName: _showSurahName,
                  showArabic: _showArabic,
                  showTranslation: _showTranslation,
                ),
              ),
            ),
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

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../widgets/share_card_data.dart';
import '../widgets/share_card_templates.dart';
import '../widgets/share_card_tools.dart';

/// Alat khusus kartu **hasil tilawah**.
///
/// Tidak ada "Font ayat" atau "Isi": kartu ini tidak memuat teks ayat, jadi
/// setelan font tidak punya arti di sini.
enum _Tool { ratio, ink, elements, backdrop }

/// Layar kartu bagikan untuk **hasil tilawah**.
///
/// Sengaja dipisah dari [ShareCardPage] (kartu ayat): susunan kartunya berbeda,
/// pilihan gayanya berbeda (lima susunan capaian), dan alat yang relevan pun
/// lebih sedikit. Yang sama hanya bahan UI-nya — bar alat dan panel setelan
/// dipakai bersama lewat `share_card_tools.dart`.
class ShareCardSessionPage extends StatefulWidget {
  final ShareCardSessionData data;

  const ShareCardSessionPage({super.key, required this.data});

  @override
  State<ShareCardSessionPage> createState() => _ShareCardSessionPageState();
}

class _ShareCardSessionPageState extends State<ShareCardSessionPage> {
  static const double _stagePadding = QurafySpacing.space4;
  static const Duration _sheetMotion = Duration(milliseconds: 260);
  static const double _sheetMaxSize = 0.5;

  late final PageController _pageController = PageController();
  final GlobalKey _panelContentKey = GlobalKey();
  double _panelHeight = 0.0;

  ShareCardBackdrop _backdrop = ShareCardBackdrop.none;
  ShareCardRatio _ratio = ShareCardRatio.story;
  double _backdropOpacity = 0.55;
  double _backdropBlur = 0.0;
  double _gradientOpacity = 0.5;
  double _glow = 0.0;
  int _styleIndex = 0;
  ShareCardGradient? _gradient;
  Color? _textColor;
  bool _showWatermark = true;
  bool _showSurahName = true;
  bool _showPlan = true;
  bool _showDay = true;
  bool _showStreak = true;
  _Tool? _activeTool;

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

  Future<void> _shareText() async {
    final data = widget.data;
    await SharePlus.instance.share(
      ShareParams(text: data.shareText, subject: data.sourceLabel),
    );
  }

  void _toggleTool(_Tool tool) {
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
    _Tool.ratio => 'Rasio kartu',
    _Tool.ink => 'Warna huruf',
    _Tool.elements => 'Elemen kartu',
    _Tool.backdrop => 'Latar kartu',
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
          'Bagikan tilawah',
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
                      _PageDots(
                        count: ShareCardSessionStyle.values.length,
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

  Widget _buildSheet(_Tool? tool) {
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
          active: _activeTool == _Tool.ratio,
          onTap: () => _toggleTool(_Tool.ratio),
        ),
        ShareCardTool(
          icon: LucideIcons.palette,
          label: 'Warna',
          active: _activeTool == _Tool.ink,
          onTap: () => _toggleTool(_Tool.ink),
        ),
        ShareCardTool(
          icon: LucideIcons.eyeOff,
          label: 'Elemen',
          active: _activeTool == _Tool.elements,
          onTap: () => _toggleTool(_Tool.elements),
        ),
        ShareCardTool(
          icon: LucideIcons.image,
          label: 'Latar',
          active: _activeTool == _Tool.backdrop,
          onTap: () => _toggleTool(_Tool.backdrop),
        ),
      ],
    );
  }

  Widget _buildToolContent(_Tool tool) => switch (tool) {
    _Tool.ratio => ShareCardRatioPicker(
      selected: _ratio,
      onChanged: (ratio) => setState(() => _ratio = ratio),
    ),
    _Tool.ink => ShareCardColorPicker(
      value: _textColor,
      onChanged: (color) => setState(() => _textColor = color),
    ),
    _Tool.elements => ShareCardElementPicker(
      watermark: _showWatermark,
      surahName: _showSurahName,
      onWatermarkChanged: (value) => setState(() => _showWatermark = value),
      onSurahNameChanged: (value) => setState(() => _showSurahName = value),
      plan: _showPlan,
      day: _showDay,
      streak: _showStreak,
      onPlanChanged: (value) => setState(() => _showPlan = value),
      onDayChanged: (value) => setState(() => _showDay = value),
      onStreakChanged: (value) => setState(() => _showStreak = value),
    ),
    _Tool.backdrop => ShareCardBackdropPicker(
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
            itemCount: ShareCardSessionStyle.values.length,
            itemBuilder: (context, index) => Center(
              child: _CardFrame(
                width: cardWidth,
                height: cardHeight,
                radius: 18.0 * cardWidth / _ratio.baseWidth,
                child: ShareCardPreview(
                  style: ShareCardStyle.kertas,
                  sessionStyle: ShareCardSessionStyle.values[index],
                  gradient: _gradient,
                  subject: ShareCardSubject.session,
                  data: widget.data,
                  backdrop: _backdrop,
                  backdropOpacity: _backdropOpacity,
                  backdropBlur: _backdropBlur,
                  gradientOpacity: _gradientOpacity,
                  glow: _glow,
                  ratio: _ratio,
                  textColor: _textColor,
                  showWatermark: _showWatermark,
                  showSurahName: _showSurahName,
                  showPlan: _showPlan,
                  showDay: _showDay,
                  showStreak: _showStreak,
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

/// Indikator posisi gaya: pil aktif memanjang, sisanya titik.
class _PageDots extends StatelessWidget {
  final int count;
  final int currentIndex;

  const _PageDots({required this.count, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: i == currentIndex ? 16.0 : 5.0,
            height: 5.0,
            decoration: BoxDecoration(
              color: i == currentIndex ? colors.ink : colors.edgeSoft,
              borderRadius: BorderRadius.circular(3.0),
            ),
          ),
      ],
    );
  }
}

/// Bingkai tipis + bayangan lembut supaya kartu terbaca sebagai kartu.
class _CardFrame extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final Widget child;

  const _CardFrame({
    required this.width,
    required this.height,
    required this.radius,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: colors.edge, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12.0,
            offset: const Offset(0.0, 3.0),
          ),
        ],
      ),
      child: child,
    );
  }
}

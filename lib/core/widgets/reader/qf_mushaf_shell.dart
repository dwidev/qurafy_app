import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../features/quran/domain/entities/mushaf_page.dart';
import '../../../features/quran/domain/entities/position.dart';
import '../../../features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import '../../../features/quran/presentation/bloc/mushaf/mushaf_page_state.dart';
import 'mushaf/mushaf_madinah_page.dart';
import '../../design_system/spacing.dart';
import '../../di/injection.dart';
import '../../extensions/context_extension.dart';

/// Ringkasan data halaman aktif yang disuplai [QfMushafShell] ke [headerBuilder].
class MushafHeaderInfo {
  /// Data halaman aktif, atau `null` saat masih memuat / gagal.
  final MushafPage? page;

  /// Nomor halaman yang sedang aktif (1–604).
  final int activePage;

  const MushafHeaderInfo({required this.page, required this.activePage});
}

/// Reusable mushaf viewer shell — padanan `QfVerseReaderShell` untuk tampilan mushaf
/// 15 baris standar Madinah.
///
/// Shell ini memiliki **UI viewer saja**: header slot, `PageView`, zoom
/// interaktif, double-tap, cache halaman via [MushafPageCubit], dan overlay
/// slot. Host (mis. `QuranMushafPage`, `KhatamMushafPage`) yang menentukan
/// header, batas halaman, posisi target, dan overlay-nya sendiri.
class QfMushafShell extends StatefulWidget {
  /// Halaman pertama yang ditampilkan.
  final int initialPage;

  /// Halaman terjauh yang boleh dicapai lewat swipe. Default 604.
  ///
  /// Mode plan mengirim halaman akhir target agar pembaca tidak melewati
  /// bagian yang ditargetkan.
  final int maxPage;

  /// Posisi akhir target. Bila tidak null, kata setelah posisi ini di-blur.
  final Position? targetEndPosition;

  /// Builder header. Dipanggil ulang setiap state halaman berubah.
  final Widget Function(BuildContext context, MushafHeaderInfo info)
  headerBuilder;

  /// Overlay penuh di atas viewer, mis. panduan gestur.
  final Widget? overlay;

  /// Dipanggil setiap halaman aktif berubah.
  final ValueChanged<int>? onPageChanged;

  /// Dipanggil saat pengguna mulai menyentuh/menggeser kanvas mushaf.
  /// Host plan memakai ini untuk menutup overlay panduan gestur.
  final VoidCallback? onUserInteraction;

  const QfMushafShell({
    super.key,
    required this.headerBuilder,
    this.initialPage = 1,
    this.maxPage = 604,
    this.targetEndPosition,
    this.overlay,
    this.onPageChanged,
    this.onUserInteraction,
  });

  @override
  State<QfMushafShell> createState() => _QfMushafShellState();
}

class _QfMushafShellState extends State<QfMushafShell>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final MushafPageCubit _mushafCubit;
  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _animController;
  Animation<Matrix4>? _zoomAnimation;

  late int _activePage;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _activePage = widget.initialPage;
    _pageController = PageController(initialPage: _activePage - 1);
    _mushafCubit = getIt<MushafPageCubit>();
    _transformController.addListener(_handleTransformChange);
    _animController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 250),
        )..addListener(() {
          if (_zoomAnimation != null) {
            _transformController.value = _zoomAnimation!.value;
          }
        });
    _mushafCubit.loadPage(_activePage);
  }

  @override
  void dispose() {
    _transformController.removeListener(_handleTransformChange);
    _pageController.dispose();
    _animController.dispose();
    _transformController.dispose();
    _mushafCubit.close();
    super.dispose();
  }

  /// Menandai status zoom agar geser halaman tidak aktif saat halaman
  /// sedang diperbesar, sehingga pan pada kanvas tidak memicu pindah halaman.
  void _handleTransformChange() {
    final bool isZoomed = _transformController.value.getMaxScaleOnAxis() > 1.01;
    if (isZoomed != _isZoomed) {
      setState(() => _isZoomed = isZoomed);
    }
  }

  void _handleDoubleTap(TapDownDetails details) {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final Matrix4 endMatrix;

    if (currentScale > 1.05) {
      endMatrix = Matrix4.identity();
    } else {
      const targetScale = 2.0;
      final tapPos = details.localPosition;
      final x = -tapPos.dx * (targetScale - 1);
      final y = -tapPos.dy * (targetScale - 1);
      endMatrix = Matrix4.identity()
        ..translateByDouble(x, y, 0.0, 1.0)
        ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
    }

    _zoomAnimation =
        Matrix4Tween(begin: _transformController.value, end: endMatrix).animate(
          CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
        );

    _animController.forward(from: 0.0);
  }

  void _handlePageChanged(int index) {
    final pageNumber = index + 1;
    setState(() => _activePage = pageNumber);
    _mushafCubit.loadPage(pageNumber);
    widget.onPageChanged?.call(pageNumber);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return BlocProvider.value(
      value: _mushafCubit,
      child: Scaffold(
        backgroundColor: colors.paper,
        body: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              child: Column(
                children: [
                  BlocBuilder<MushafPageCubit, MushafPageState>(
                    bloc: _mushafCubit,
                    builder: (context, state) {
                      final pageData = state is MushafPageLoaded
                          ? state.page
                          : null;
                      return widget.headerBuilder(
                        context,
                        MushafHeaderInfo(
                          page: pageData,
                          activePage: _activePage,
                        ),
                      );
                    },
                  ),
                  Expanded(child: _buildBody()),
                ],
              ),
            ),
            if (widget.overlay != null) Positioned.fill(child: widget.overlay!),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final colors = context.colors;
    final maxAllowedPage = math.min(
      604,
      math.max(widget.initialPage, widget.maxPage),
    );

    return PageView.builder(
      controller: _pageController,
      reverse: true,
      physics: _isZoomed
          ? const NeverScrollableScrollPhysics()
          : const ClampingScrollPhysics(),
      itemCount: maxAllowedPage,
      onPageChanged: _handlePageChanged,
      itemBuilder: (context, index) {
        final pageNumber = index + 1;
        return BlocBuilder<MushafPageCubit, MushafPageState>(
          bloc: _mushafCubit,
          builder: (context, state) {
            final cached = _mushafCubit.getCachedPage(pageNumber);
            if (cached != null) {
              return GestureDetector(
                onDoubleTapDown: _handleDoubleTap,
                child: InteractiveViewer(
                  transformationController: _transformController,
                  minScale: 1.0,
                  maxScale: 3.5,
                  clipBehavior: Clip.hardEdge,
                  onInteractionStart: (_) => widget.onUserInteraction?.call(),
                  child: MushafMadinahPage(
                    pageData: cached,
                    targetEndPosition: widget.targetEndPosition,
                  ),
                ),
              );
            }

            if (state is MushafPageError && pageNumber == _activePage) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(QurafySpacing.space6),
                  child: Text(
                    'Gagal memuat: ${state.failure.message}',
                    textAlign: TextAlign.center,
                    style: context.typography.caption.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ),
              );
            }

            return Center(
              child: CircularProgressIndicator(color: colors.accent),
            );
          },
        );
      },
    );
  }
}

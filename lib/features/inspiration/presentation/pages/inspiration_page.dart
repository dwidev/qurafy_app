import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/errors/error_category.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/qf_error_view.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import '../../domain/entities/inspiration_category.dart';
import '../cubit/inspiration_categories_cubit.dart';
import '../widgets/inspiration_category_card.dart';
import '../widgets/inspiration_cover.dart';
import 'inspiration_detail_page.dart';

/// Katalog inspirasi: banner parallax, satu kartu "Inspirasi hari ini", lalu
/// grid dua kolom berisi semua kategori.
class InspirationPage extends StatelessWidget {
  static const String path = '/inspiration';

  const InspirationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.read<LocaleCubit>().state.code;

    return BlocProvider(
      create: (_) => getIt<InspirationCategoriesCubit>()..load(lang),
      child: const _InspirationView(),
    );
  }
}

class _InspirationView extends StatelessWidget {
  const _InspirationView();

  /// Kategori "hari ini" dipilih dari tanggal supaya stabil dalam sehari dan
  /// tidak berubah setiap rebuild.
  InspirationCategory? _todayCategory(List<InspirationCategory> categories) {
    if (categories.isEmpty) return null;
    final now = DateTime.now();
    final dayIndex = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(2026, 1, 1)).inDays;
    return categories[dayIndex.abs() % categories.length];
  }

  void _open(BuildContext context, InspirationCategory category) {
    context.push(InspirationDetailPage.pathFor(category.slug));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.paper,
      body: BlocBuilder<InspirationCategoriesCubit, InspirationCategoriesState>(
        builder: (context, state) {
          final categories = state is InspirationCategoriesLoaded
              ? state.categories
              : const <InspirationCategory>[];
          final today = _todayCategory(categories);

          return CustomScrollView(
            slivers: [
              _Banner(featured: today),
              if (state is InspirationCategoriesLoading) ..._loadingSlivers(),
              if (state is InspirationCategoriesError)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: QfErrorView(
                    category: errorCategoryFromCode(state.code),
                    onRetry: () => context
                        .read<InspirationCategoriesCubit>()
                        .load(context.read<LocaleCubit>().state.code),
                  ),
                ),
              if (state is InspirationCategoriesLoaded) ...[
                if (categories.isEmpty)
                  SliverFillRemaining(hasScrollBody: false, child: _Empty())
                else ...[
                  if (today != null) _todaySliver(context, today),
                  _allCategoriesHeader(context),
                  _gridSliver(context, categories),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _loadingSlivers() {
    return [
      SliverPadding(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: QurafySpacing.space3,
            crossAxisSpacing: QurafySpacing.space3,
            childAspectRatio: 0.9,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => const QfShimmer(child: SizedBox.expand()),
            childCount: 6,
          ),
        ),
      ),
    ];
  }

  Widget _todaySliver(BuildContext context, InspirationCategory today) {
    final l10n = context.l10n;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space5,
          QurafySpacing.space4,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            QfSectionLabel(l10n.inspirationTodayTitle),
            const SizedBox(height: QurafySpacing.space2),
            InspirationCategoryCard(
              category: today,
              aspectRatio: 16 / 9,
              onTap: () => _open(context, today),
            ),
          ],
        ),
      ),
    );
  }

  Widget _allCategoriesHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space5,
          QurafySpacing.space4,
          QurafySpacing.space2,
        ),
        child: QfSectionLabel(context.l10n.inspirationAllCategories),
      ),
    );
  }

  Widget _gridSliver(
    BuildContext context,
    List<InspirationCategory> categories,
  ) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        0,
        QurafySpacing.space4,
        QurafySpacing.space8,
      ),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: QurafySpacing.space3,
          crossAxisSpacing: QurafySpacing.space3,
          childAspectRatio: 0.9,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final category = categories[index];
          return InspirationCategoryCard(
            category: category,
            onTap: () => _open(context, category),
          );
        }, childCount: categories.length),
      ),
    );
  }
}

/// Banner parallax: cover kategori hari ini (atau gradient bila belum ada),
/// melebur ke paper di bawah.
class _Banner extends StatelessWidget {
  final InspirationCategory? featured;

  const _Banner({required this.featured});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = MediaQuery.sizeOf(context).width;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: 210.0,
      // Bar gelap khas Qurafy: judul putih tetap terbaca saat banner
      // menyusut jadi app bar.
      backgroundColor: colors.planSurfaceStart,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(LucideIcons.arrowLeft, size: 20.0),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        context.l10n.homeShortcutInspiration,
        style: context.typography.heading.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 18.0,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [StretchMode.zoomBackground, StretchMode.fadeTitle],
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (featured != null)
              RepaintBoundary(
                child: InspirationCover(slug: featured!.slug, width: width),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.planSurfaceStart.withValues(alpha: 0.65),
                    colors.planSurfaceEnd.withValues(alpha: 0.15),
                    colors.planSurfaceEnd.withValues(alpha: 0.9),
                    colors.paper,
                  ],
                  stops: const [0.0, 0.4, 0.85, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space6),
        child: Text(
          context.l10n.inspirationEmpty,
          textAlign: TextAlign.center,
          style: context.typography.body.copyWith(color: colors.muted),
        ),
      ),
    );
  }
}

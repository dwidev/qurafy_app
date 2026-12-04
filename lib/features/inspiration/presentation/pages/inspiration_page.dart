import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/errors/error_category.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/qf_error_view.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import '../../domain/entities/inspiration_category.dart';
import '../cubit/inspiration_categories_cubit.dart';
import '../cubit/inspiration_detail_cubit.dart';
import '../widgets/inspiration_category_card.dart';
import '../widgets/inspiration_cover.dart';
import 'inspiration_detail_page.dart';

/// Katalog inspirasi: banner parallax berisi ayat "Inspirasi hari ini", lalu
/// grid dua kolom berisi semua kategori.
class InspirationPage extends StatelessWidget {
  static const String path = '/inspiration';

  const InspirationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.read<LocaleCubit>().state.code;

    // Inspiration sengaja selalu gelap: cover dan banner terasa seperti
    // galeri malam, bukan halaman pengaturan biasa.
    return Theme(
      data: QurafyTheme.dark,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => getIt<InspirationCategoriesCubit>()..load(lang),
          ),
          BlocProvider(create: (_) => getIt<InspirationDetailCubit>()),
        ],
        child: const _InspirationView(),
      ),
    );
  }
}

class _InspirationView extends StatefulWidget {
  const _InspirationView();

  @override
  State<_InspirationView> createState() => _InspirationViewState();
}

class _InspirationViewState extends State<_InspirationView> {
  /// Indeks hari (stabil dalam sehari) untuk memilih kategori & ayat.
  static int get _dayIndex {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(2026, 1, 1)).inDays.abs();
  }

  String? _loadedSlug;

  InspirationCategory? _todayCategory(List<InspirationCategory> categories) {
    if (categories.isEmpty) return null;
    return categories[_dayIndex % categories.length];
  }

  /// Ayat hari ini diambil dari detail kategori hari itu (memakai cache yang
  /// sama), bukan request baru per ayat.
  InspirationVerse? _todayVerse(InspirationCategory? category) {
    if (category == null || _loadedSlug != category.slug) return null;
    final state = context.read<InspirationDetailCubit>().state;
    if (state is! InspirationDetailLoaded) return null;
    final verses = state.detail.verses;
    if (verses.isEmpty) return null;
    return verses[_dayIndex % verses.length];
  }

  void _loadToday(InspirationCategory category) {
    if (_loadedSlug == category.slug) return;
    _loadedSlug = category.slug;
    context.read<InspirationDetailCubit>().load(
      slug: category.slug,
      lang: context.read<LocaleCubit>().state.code,
    );
  }

  void _open(BuildContext context, InspirationCategory category) {
    context.push(InspirationDetailPage.pathFor(category.slug));
  }

  void _openVerse(BuildContext context, InspirationVerse verse) {
    context.push(
      '${AppRouter.quranReaderPath}'
      '?surahName=${Uri.encodeComponent(verse.surahName)}'
      '&chapter=${verse.chapterNumber}'
      '&initialVerse=${verse.ayahNumber}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.paper,
      body:
          BlocConsumer<InspirationCategoriesCubit, InspirationCategoriesState>(
            listener: (context, state) {
              if (state is InspirationCategoriesLoaded) {
                final today = _todayCategory(state.categories);
                if (today != null) _loadToday(today);
              }
            },
            builder: (context, state) {
              final categories = state is InspirationCategoriesLoaded
                  ? state.categories
                  : const <InspirationCategory>[];
              final today = _todayCategory(categories);

              return CustomScrollView(
                slivers: [
                  BlocBuilder<InspirationDetailCubit, InspirationDetailState>(
                    buildWhen: (previous, current) =>
                        previous.runtimeType != current.runtimeType ||
                        current is InspirationDetailLoaded,
                    builder: (context, _) => _Banner(
                      verse: _todayVerse(today),
                      onTap: () {
                        final verse = _todayVerse(today);
                        if (verse != null) _openVerse(context, verse);
                      },
                    ),
                  ),
                  if (state is InspirationCategoriesLoading)
                    ..._loadingSlivers(),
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
            childAspectRatio: 1.45,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => const QfShimmer(child: SizedBox.expand()),
            childCount: 6,
          ),
        ),
      ),
    ];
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
          mainAxisSpacing: QurafySpacing.space2,
          crossAxisSpacing: QurafySpacing.space2,
          childAspectRatio: 1.0,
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

/// Banner parallax: cover kategori hari ini, dan ayat "Inspirasi hari ini"
/// langsung di area judulnya.
class _Banner extends StatelessWidget {
  final InspirationVerse? verse;
  final VoidCallback onTap;

  const _Banner({required this.verse, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: 300.0,
      backgroundColor: colors.planSurfaceStart,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(LucideIcons.arrowLeft, size: 20.0),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        l10n.homeShortcutInspiration,
        style: typography.heading.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 18.0,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [StretchMode.zoomBackground, StretchMode.fadeTitle],
        background: GestureDetector(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: InspirationCover(
                  slug: '',
                  assetPath: InspirationCover.bannerAsset,
                  width: width,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  // Atas bersih supaya foto + parallax terlihat, lalu gradient
                  // gelap khas Qurafy menguat ke bawah untuk ayat hari ini —
                  // sama seperti gradient kartu kategori.
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.planSurfaceStart.withValues(alpha: 0.0),
                      colors.planSurfaceEnd.withValues(alpha: 0.35),
                      colors.planSurfaceStart.withValues(alpha: 0.92),
                      colors.planSurfaceStart,
                    ],
                    stops: const [0.0, 0.45, 0.86, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: QurafySpacing.space4,
                right: QurafySpacing.space4,
                bottom: QurafySpacing.space4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.inspirationTodayTitle,
                      style: typography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    if (verse == null)
                      Text(
                        l10n.inspirationTodayLoading,
                        style: typography.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 13.0,
                        ),
                      )
                    else ...[
                      Text(
                        verse!.displayText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: typography.arabic.copyWith(
                          color: Colors.white,
                          height: 1.7,
                          fontSize: 20.0,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        verse!.displayTranslation,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        verse!.reference,
                        style: typography.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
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

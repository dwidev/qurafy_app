import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/errors/error_category.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/qf_error_view.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/share_card/domain/entities/share_card_data.dart';

import '../../domain/entities/inspiration_category.dart';
import '../cubit/inspiration_categories_cubit.dart';
import '../cubit/inspiration_detail_cubit.dart';
import '../widgets/inspiration_category_card.dart';
import '../widgets/inspiration_arabic_text.dart';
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

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => getIt<InspirationCategoriesCubit>()..load(lang),
        ),
        BlocProvider(create: (_) => getIt<InspirationDetailCubit>()),
      ],
      child: const _InspirationView(),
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

  void _shareVerse(BuildContext context, InspirationVerse verse) {
    final data = ShareCardVerseData.fromVerse(
      surahName: verse.surahName,
      surahNameArabic: verse.surahNameArabic,
      surahNumber: '${verse.surahNumber}',
      verseLabel: '${verse.ayahNumber}',
      arabicText: verse.displayText,
      translation: verse.displayTranslation,
      positionLabel: verse.positionLabel,
    );
    context.push(AppRouter.shareCardPath, extra: data);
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
                      onShare: () {
                        final verse = _todayVerse(today);
                        if (verse != null) _shareVerse(context, verse);
                      },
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
            crossAxisCount: 3,
            mainAxisSpacing: QurafySpacing.space2,
            crossAxisSpacing: QurafySpacing.space2,
            childAspectRatio: 0.8,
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
          childAspectRatio: 1.5,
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
  final VoidCallback onShare;

  const _Banner({
    required this.verse,
    required this.onTap,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: 340.0,
      backgroundColor: colors.paper,
      surfaceTintColor: Colors.transparent,
      foregroundColor: colors.ink,
      leading: IconButton(
        icon: const Icon(LucideIcons.arrowLeft, size: 20.0),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        l10n.homeShortcutInspiration,
        style: typography.heading.copyWith(
          color: colors.ink,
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
                  // Scrim putih hanya di tepi atas (judul) dan bawah (panel),
                  // foto tetap terlihat di tengah.
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.paper.withValues(alpha: 0.88),
                      colors.paper.withValues(alpha: 0.15),
                      colors.paper.withValues(alpha: 0.0),
                      colors.paper,
                    ],
                    stops: const [0.0, 0.2, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: QurafySpacing.space3,
                right: QurafySpacing.space3,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(
                    QurafySpacing.space4,
                    QurafySpacing.space2,
                    QurafySpacing.space2,
                    QurafySpacing.space4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20.0),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.inspirationTodayTitle,
                              style: typography.body.copyWith(
                                color: colors.ink,
                                fontSize: 13.0,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: verse == null ? null : onShare,
                            tooltip: l10n.coreShareLabel,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              LucideIcons.share2,
                              size: 17.0,
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                      if (verse == null)
                        Padding(
                          padding: const EdgeInsets.only(
                            right: QurafySpacing.space2,
                          ),
                          child: Text(
                            l10n.inspirationTodayLoading,
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontSize: 13.0,
                            ),
                          ),
                        )
                      else ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            right: QurafySpacing.space2,
                          ),
                          child: InspirationArabicText(
                            verse: verse!,
                            maxLines: 2,
                            style: typography.arabic.copyWith(
                              color: colors.ink,
                              height: 1.7,
                              fontSize: 20.0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Padding(
                          padding: const EdgeInsets.only(
                            right: QurafySpacing.space2,
                          ),
                          child: Text(
                            verse!.displayTranslation,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          verse!.reference,
                          style: typography.caption.copyWith(
                            color: colors.accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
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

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
import 'package:qurafy_app/core/widgets/qf_error_view.dart';

import '../../domain/entities/inspiration_category.dart';
import '../cubit/inspiration_detail_cubit.dart';
import '../widgets/inspiration_circle_button.dart';
import '../widgets/inspiration_cover.dart';
import '../widgets/inspiration_verse_card.dart';

/// Detail satu kategori: header foto dengan parallax, deskripsi, daftar ayat.
class InspirationDetailPage extends StatelessWidget {
  final String slug;

  const InspirationDetailPage({super.key, required this.slug});

  static String pathFor(String slug) => '/inspiration/$slug';

  @override
  Widget build(BuildContext context) {
    final lang = context.read<LocaleCubit>().state.code;

    return BlocProvider(
      create: (_) =>
          getIt<InspirationDetailCubit>()..load(slug: slug, lang: lang),
      child: _DetailView(slug: slug),
    );
  }
}

class _DetailView extends StatelessWidget {
  final String slug;

  const _DetailView({required this.slug});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: BlocBuilder<InspirationDetailCubit, InspirationDetailState>(
        builder: (context, state) {
          if (state is InspirationDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is InspirationDetailError) {
            if (state.notFound) {
              return _NotFounded(
                onBack: () => Navigator.of(context).maybePop(),
              );
            }
            return QfErrorView(
              category: errorCategoryFromCode(state.code),
              onRetry: () {
                final cubit = context.read<InspirationDetailCubit>();
                cubit.load(
                  slug: slug,
                  lang: context.read<LocaleCubit>().state.code,
                );
              },
            );
          }

          final detail = (state as InspirationDetailLoaded).detail;
          return _DetailSlivers(detail: detail);
        },
      ),
    );
  }
}

class _NotFounded extends StatelessWidget {
  final VoidCallback onBack;

  const _NotFounded({required this.onBack});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(QurafySpacing.space6),
                child: Text(
                  context.l10n.inspirationCategoryNotFound,
                  textAlign: TextAlign.center,
                  style: context.typography.body.copyWith(color: colors.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSlivers extends StatelessWidget {
  final InspirationCategoryDetail detail;

  const _DetailSlivers({required this.detail});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          stretch: true,
          expandedHeight: 230.0,
          // Bar gelap khas Qurafy supaya panah putih tetap terbaca saat
          // header menyusut di atas halaman putih.
          backgroundColor: colors.paper,
          surfaceTintColor: Colors.transparent,
          foregroundColor: colors.ink,
          leading: Padding(
            padding: const EdgeInsets.only(left: QurafySpacing.space2),
            child: InspirationCircleButton(
              icon: LucideIcons.arrowLeft,
              size: 20.0,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            stretchModes: const [
              StretchMode.zoomBackground,
              StretchMode.fadeTitle,
            ],
            background: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: InspirationCover(slug: detail.slug, width: width),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        colors.paper.withValues(alpha: 0.88),
                        colors.paper.withValues(alpha: 0.0),
                        colors.paper,
                      ],
                      stops: const [0.0, 0.45, 1.0],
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
                        detail.title,
                        style: typography.heading.copyWith(
                          color: colors.ink,
                          fontSize: 24.0,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        l10n.inspirationAyahCount(detail.verses.length),
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space3,
              QurafySpacing.space4,
              0,
            ),
            child: Text(
              detail.description,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14.0,
                height: 1.6,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space8,
          ),
          sliver: SliverList.separated(
            itemCount: detail.verses.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: QurafySpacing.space3),
            itemBuilder: (context, index) {
              final verse = detail.verses[index];
              return InspirationVerseCard(
                verse: verse,
                onTap: () => context.push(
                  '${AppRouter.quranReaderPath}'
                  '?surahName=${Uri.encodeComponent(verse.surahName)}'
                  '&chapter=${verse.chapterNumber}'
                  '&initialVerse=${verse.ayahNumber}',
                ),
              );
            },
          ),
        ),
        if (detail.translationResource.attribution.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                0,
                QurafySpacing.space4,
                QurafySpacing.space8,
              ),
              child: Text(
                l10n.quranTranslationCredit(
                  detail.translationResource.attribution,
                ),
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.0,
                  height: 1.4,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

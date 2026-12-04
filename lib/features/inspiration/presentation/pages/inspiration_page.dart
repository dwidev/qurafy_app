import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/errors/error_category.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/qf_error_view.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import '../cubit/inspiration_categories_cubit.dart';
import '../widgets/inspiration_category_card.dart';
import 'inspiration_detail_page.dart';

/// Katalog inspirasi: grid dua kolom berisi kategori dari server.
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          l10n.homeShortcutInspiration,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<InspirationCategoriesCubit, InspirationCategoriesState>(
        builder: (context, state) {
          if (state is InspirationCategoriesLoading) {
            return GridView.builder(
              padding: const EdgeInsets.all(QurafySpacing.space4),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: QurafySpacing.space3,
                crossAxisSpacing: QurafySpacing.space3,
                childAspectRatio: 4 / 5,
              ),
              itemCount: 6,
              itemBuilder: (context, index) =>
                  const QfShimmer(child: SizedBox.expand()),
            );
          }

          if (state is InspirationCategoriesError) {
            return QfErrorView(
              category: errorCategoryFromCode(state.code),
              onRetry: () => context.read<InspirationCategoriesCubit>().load(
                context.read<LocaleCubit>().state.code,
              ),
            );
          }

          final categories = state is InspirationCategoriesLoaded
              ? state.categories
              : const [];

          if (categories.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(QurafySpacing.space6),
                child: Text(
                  l10n.inspirationEmpty,
                  textAlign: TextAlign.center,
                  style: typography.body.copyWith(color: colors.muted),
                ),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: QurafySpacing.space3,
              crossAxisSpacing: QurafySpacing.space3,
              childAspectRatio: 4 / 5,
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return InspirationCategoryCard(
                category: category,
                onTap: () =>
                    context.push(InspirationDetailPage.pathFor(category.slug)),
              );
            },
          );
        },
      ),
    );
  }
}

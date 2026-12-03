import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/localization/failure_copy.dart';
import 'package:qurafy_app/core/router/app_navigator.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_text_field.dart';
import 'package:qurafy_app/core/widgets/qf_native_confirm_dialog.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/surah_list/surah_list_bloc.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/surah_list/surah_list_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/surah_list/surah_list_state.dart';

class SurahPage extends StatelessWidget {
  const SurahPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<SurahListBloc>()..add(const LoadSurahListEvent()),
      child: const _SurahPageView(),
    );
  }
}

class _SurahPageView extends StatefulWidget {
  const _SurahPageView();

  @override
  State<_SurahPageView> createState() => _SurahPageViewState();
}

class _SurahPageViewState extends State<_SurahPageView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.surahTitle,
              style: typography.heading.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
            ),
            Text(
              context.l10n.surahSubtitle,
              style: typography.caption.copyWith(color: colors.muted),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(LucideIcons.headphones, color: colors.ink, size: 20),
            tooltip: context.l10n.surahMurottalTooltip,
            onPressed: () async {
              final authState = context.read<AuthBloc>().state;
              if (authState is! Authenticated) {
                final proceed = await QfNativeConfirmDialog.show(
                  context: context,
                  title: context.l10n.surahLoginRequiredTitle,
                  message: context.l10n.surahLoginRequiredMessage,
                  confirmLabel: context.l10n.surahSignInNow,
                  cancelLabel: context.l10n.surahLater,
                );
                if (proceed == true && context.mounted) {
                  context.push(AppRouter.loginPath);
                }
                return;
              }
              if (context.mounted) {
                context.push(AppRouter.mediaPlayerPath);
              }
            },
          ),
          IconButton(
            icon: Icon(
              LucideIcons.slidersHorizontal,
              color: colors.ink,
              size: 20,
            ),
            tooltip: context.l10n.surahReaderPreferencesTooltip,
            onPressed: () => context.push(AppRouter.readerPreferencesPath),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Input
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space3,
            ),
            // Tombol hapus hanya muncul setelah ada isi, jadi kolom ini perlu
            // ikut dibangun ulang tiap ketukan — dulu tanpa `setState`, tombol
            // itu tak pernah sempat tampil.
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, value, _) {
                return QfTextField(
                  controller: _searchController,
                  hint: context.l10n.surahSearchHint,
                  onChanged: (val) {
                    context.read<SurahListBloc>().add(SearchSurahEvent(val));
                  },
                  prefixIcon: Icon(
                    LucideIcons.search,
                    color: colors.faint,
                    size: 20,
                  ),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(
                            LucideIcons.x,
                            color: colors.muted,
                            size: 18,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            context.read<SurahListBloc>().add(
                              const SearchSurahEvent(''),
                            );
                          },
                        ),
                );
              },
            ),
          ),

          // Surah List via BLoC
          Expanded(
            child: BlocBuilder<SurahListBloc, SurahListState>(
              builder: (context, state) {
                if (state is SurahListLoading) {
                  return const QfShimmer(
                    child: SingleChildScrollView(
                      physics: NeverScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                          QfSurahTileSkeleton(),
                        ],
                      ),
                    ),
                  );
                }

                if (state is SurahListError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          localizedFailureMessage(
                            context,
                            message: state.message,
                          ),
                          style: typography.body.copyWith(color: colors.muted),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: QurafySpacing.space3),
                        TextButton.icon(
                          onPressed: () {
                            context.read<SurahListBloc>().add(
                              const LoadSurahListEvent(),
                            );
                          },
                          icon: Icon(
                            LucideIcons.refreshCw,
                            size: 16,
                            color: colors.accent,
                          ),
                          label: Text(
                            context.l10n.commonRetry,
                            style: typography.caption.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (state is SurahListLoaded) {
                  if (state.filteredSurahs.isEmpty) {
                    return Center(
                      child: Text(
                        context.l10n.surahNotFound,
                        style: typography.body.copyWith(color: colors.muted),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: state.filteredSurahs.length,
                    itemBuilder: (context, index) {
                      final surah = state.filteredSurahs[index];
                      return InkWell(
                        onTap: () {
                          AppNavigator.openQuranReader(
                            context,
                            surahName: surah.name,
                            chapter: surah.number,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space4,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: colors.edgeSoft,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              // Number
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: colors.edgeSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    '${surah.number}',
                                    style: typography.body.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colors.body,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),

                              // Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      surah.name,
                                      style: typography.body.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${surah.translation} • ${context.l10n.surahAyahCount(surah.totalVerses)} • ${surah.revelation}',
                                      style: typography.caption.copyWith(
                                        color: colors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Arabic name
                              Text(
                                surah.arabicName,
                                style: typography.arabic.copyWith(
                                  color: colors.accent,
                                  fontSize: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}

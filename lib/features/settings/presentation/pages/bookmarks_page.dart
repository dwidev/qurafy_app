import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../../saved_verses/domain/entities/saved_verse.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_bloc.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_event.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_state.dart';
import '../../../saved_verses/presentation/widgets/add_bookmark_note_sheet.dart';
import '../../../saved_verses/presentation/widgets/saved_verse_card.dart';

class BookmarksPage extends StatelessWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<SavedVersesBloc>()..add(const LoadSavedVersesEvent()),
      child: const _BookmarksPageView(),
    );
  }
}

class _BookmarksPageView extends StatefulWidget {
  const _BookmarksPageView();

  @override
  State<_BookmarksPageView> createState() => _BookmarksPageViewState();
}

class _BookmarksPageViewState extends State<_BookmarksPageView> {
  final ScrollController _scrollController = ScrollController();
  int _selectedTabIndex = 0; // 0: Favorit (Love), 1: Bookmark & Catatan

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (currentScroll >= (maxScroll - 200)) {
      context.read<SavedVersesBloc>().add(const LoadMoreSavedVersesEvent());
    }
  }

  void _openReader(SavedVerse item) {
    context.push(
      '${AppRouter.quranReaderPath}?chapter=${item.surahNumber}&surahName=${Uri.encodeComponent(item.surahName)}&initialVerse=${item.verseNumber}',
    );
  }

  void _editNote(BuildContext blocContext, SavedVerse item) {
    AddBookmarkNoteSheet.show(
      context,
      surahNumber: item.surahNumber,
      surahName: item.surahName,
      verseNumber: item.verseNumber,
      initialNote: item.note,
      onSave: (newNote) {
        blocContext.read<SavedVersesBloc>().add(
          UpdateBookmarkNoteEvent(id: item.id, note: newNote),
        );
      },
    );
  }

  void _deleteVerse(BuildContext blocContext, SavedVerse item) {
    blocContext.read<SavedVersesBloc>().add(DeleteSavedVerseEvent(item.id));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ayat berhasil dihapus dari simpanan.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Simpanan Ayat',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<SavedVersesBloc, SavedVersesState>(
        builder: (context, state) {
          if (state is SavedVersesLoading) {
            return const Padding(
              padding: EdgeInsets.all(QurafySpacing.space4),
              child: QfShimmer(child: QfVerseCardSkeleton()),
            );
          }

          if (state is SavedVersesError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.alertCircle,
                      size: 36,
                      color: colors.muted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      style: typography.body.copyWith(color: colors.ink),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.ink,
                        foregroundColor: colors.paper,
                      ),
                      onPressed: () {
                        context.read<SavedVersesBloc>().add(
                          const LoadSavedVersesEvent(forceRefresh: true),
                        );
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final verses = state is SavedVersesLoaded
              ? state.verses
              : <SavedVerse>[];
          final favorites = verses
              .where((v) => v.type == SavedVerseType.favorite)
              .toList();
          final bookmarks = verses
              .where((v) => v.type == SavedVerseType.bookmark)
              .toList();

          final currentList = _selectedTabIndex == 0 ? favorites : bookmarks;
          final isLoadingMore =
              state is SavedVersesLoaded && state.isLoadingMore;

          return Column(
            children: [
              // Segmented Tab Selector (Favorit & Bookmark)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: 8.0,
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Row(
                    children: [
                      _buildTab(
                        icon: LucideIcons.heart,
                        label: 'Favorit (${favorites.length})',
                        index: 0,
                        colors: colors,
                        typography: typography,
                      ),
                      _buildTab(
                        icon: LucideIcons.bookmarkCheck,
                        label: 'Bookmark (${bookmarks.length})',
                        index: 1,
                        colors: colors,
                        typography: typography,
                      ),
                    ],
                  ),
                ),
              ),
              Divider(color: colors.edgeSoft, height: 1.0),

              // Saved Verses List View with Infinite Scrolling Load More
              Expanded(
                child: currentList.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: colors.edgeSoft,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _selectedTabIndex == 0
                                      ? LucideIcons.heart
                                      : LucideIcons.bookmark,
                                  size: 22,
                                  color: colors.faint,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _selectedTabIndex == 0
                                    ? 'Belum ada ayat favorit'
                                    : 'Belum ada bookmark ayat',
                                style: typography.body.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colors.ink,
                                  fontSize: 15.0,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _selectedTabIndex == 0
                                    ? 'Ketuk ikon love pada ayat di pembaca Al-Qur\'an untuk menandai ayat favorit Anda.'
                                    : 'Tandai ayat dengan bookmark dan tambahkan catatan tadabbur pribadi.',
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                  fontSize: 12.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          context.read<SavedVersesBloc>().add(
                            const LoadSavedVersesEvent(forceRefresh: true),
                          );
                        },
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(QurafySpacing.space4),
                          itemCount:
                              currentList.length + (isLoadingMore ? 1 : 0),
                          itemBuilder: (listContext, index) {
                            if (index >= currentList.length) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16.0),
                                child: Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final item = currentList[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: SavedVerseCard(
                                verse: item,
                                onTap: () => _openReader(item),
                                onDelete: () => _deleteVerse(context, item),
                                onEditNote: _selectedTabIndex == 1
                                    ? () => _editNote(context, item)
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTab({
    required IconData icon,
    required String label,
    required int index,
    required dynamic colors,
    required dynamic typography,
  }) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? colors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? colors.paper : colors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: typography.caption.copyWith(
                  color: isSelected ? colors.paper : colors.muted,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

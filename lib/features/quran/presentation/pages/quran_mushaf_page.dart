import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_ayah_save_actions.dart';
import '../../../../core/widgets/reader/mushaf/qf_mushaf_ayah_sheet.dart';
import '../../../../core/widgets/reader/mushaf/qf_mushaf_header.dart';
import '../../../../core/widgets/reader/qf_mushaf_shell.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_bloc.dart';
import '../../../saved_verses/presentation/bloc/saved_verses_event.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';

/// Reader mushaf 15 baris per halaman standar Madinah (Naskh) — mode global.
///
/// Halaman ini hanya menyuplai konfigurasi mode baca bebas (tanpa timer, tanpa
/// batas target) ke [QfMushafShell]. Untuk mode sesi plan khatam lihat
/// `KhatamMushafPage`.
class QuranMushafPage extends StatelessWidget {
  final int initialPage;

  const QuranMushafPage({super.key, this.initialPage = 1});

  @override
  Widget build(BuildContext context) {
    final isGuest = getIt<AuthBloc>().state is! Authenticated;
    final settingsState = context.read<SettingsBloc>().state;
    final recitationId = settingsState is SettingsLoaded
        ? settingsState.settings.recitationId
        : 7;

    return BlocProvider<SavedVersesBloc>(
      create: (_) => getIt<SavedVersesBloc>(),
      child: _QuranMushafView(
        initialPage: initialPage,
        isGuest: isGuest,
        recitationId: recitationId,
      ),
    );
  }
}

class _QuranMushafView extends StatefulWidget {
  final int initialPage;
  final bool isGuest;
  final int recitationId;

  const _QuranMushafView({
    required this.initialPage,
    required this.isGuest,
    required this.recitationId,
  });

  @override
  State<_QuranMushafView> createState() => _QuranMushafViewState();
}

class _QuranMushafViewState extends State<_QuranMushafView> {
  final GlobalKey<QfMushafShellState> _shellKey =
      GlobalKey<QfMushafShellState>();
  int? _loadedSurah;

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<SavedVersesBloc>().state;

    return QfMushafShell(
      key: _shellKey,
      initialPage: widget.initialPage,
      recitationId: widget.recitationId,
      savedSurahId: _loadedSurah,
      favoriteAyahs: saved.currentSurahFavorites,
      bookmarkedAyahs: saved.currentSurahBookmarks,
      onAyahTap: _showAyahSheet,
      headerBuilder: (context, info) {
        _loadSavedStatus(info.page?.surahsOnPage.firstOrNull?.id);
        final surah = info.page?.surahsOnPage.firstOrNull;
        return QfMushafHeader(
          surahName: surah?.nameSimple ?? '',
          surahNameArabic: surah?.nameArabic ?? '',
          pageNumber: info.page?.pageNumber ?? info.activePage,
          juzNumber: info.page?.juzNumber ?? 1,
          onBackPressed: () => context.pop(),
        );
      },
    );
  }

  /// Muat status simpan/favorit untuk surah yang sedang tampil, sekali per
  /// surah. Header dipanggil setiap halaman berubah, jadi ini juga satu-satunya
  /// tempat yang tahu surah mana yang aktif.
  void _loadSavedStatus(int? surahId) {
    if (widget.isGuest || surahId == null || surahId == _loadedSurah) return;
    _loadedSurah = surahId;

    // Ditunda satu frame: header dibangun di tengah build, sedangkan `add`
    // memicu emit state yang akan me-rebuild pohon yang sama.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SavedVersesBloc>().add(LoadSurahSavedStatusEvent(surahId));
    });
  }

  Future<void> _showAyahSheet(
    int surahId,
    int ayahNumber,
    String? ayahText,
    String? translation,
    int juzNumber,
  ) async {
    final surah = quranSurahs.firstWhere(
      (s) => s.number == surahId,
      orElse: () => quranSurahs.first,
    );

    final saved = context.read<SavedVersesBloc>().state;
    final isBookmarked = saved.currentSurahBookmarks.contains(ayahNumber);
    final isFavorite = saved.currentSurahFavorites.contains(ayahNumber);

    final action = await QfMushafAyahSheet.show(
      context,
      surahName: surah.name,
      surahNameArabic: surah.arabicName,
      ayahNumber: ayahNumber,
      juzNumber: juzNumber,
      ayahText: ayahText,
      translation: translation,
      isPlaying: _shellKey.currentState?.isAudioPlaying ?? false,
      isBookmarked: isBookmarked,
      isFavorite: isFavorite,
      canSave: !widget.isGuest,
    );

    if (!mounted) return;

    switch (action) {
      case MushafAyahAction.bookmark:
        context.toggleAyahBookmark(
          surahNumber: surahId,
          surahName: surah.name,
          verseNumber: ayahNumber,
          isBookmarked: isBookmarked,
        );
      case MushafAyahAction.favorite:
        context.toggleAyahFavorite(
          surahNumber: surahId,
          verseNumber: ayahNumber,
        );
      case MushafAyahAction.playAudio:
        _toggleAyahAudio(surahId, ayahNumber);
      case null:
        break;
    }
  }

  /// Memutar/berhenti audio murottal ayat lewat shell (flowing word ikut
  /// aktif). Menekan lagi menghentikan pemutaran.
  void _toggleAyahAudio(int surahId, int ayahNumber) {
    final shell = _shellKey.currentState;
    if (shell == null) return;

    if (shell.isAudioPlaying) {
      shell.stopAudio();
    } else {
      shell.playAyah('$surahId:$ayahNumber');
    }
  }
}

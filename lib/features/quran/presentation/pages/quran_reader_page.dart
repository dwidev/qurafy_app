import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/reader/reader_verse_source.dart';
import '../../../../core/widgets/reader/qf_reader_shell.dart';
import '../../../quran/domain/entities/position.dart';
import '../../../settings/domain/entities/user_settings.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../../presentation/reader/verse_sources/surah_verse_source.dart';
import '../bloc/audio/quran_audio_cubit.dart';
import '../bloc/reader/reader_bloc.dart';
import '../bloc/reader/reader_state.dart';

/// Thin host for the plain surah reader.
///
/// All reader UI, scroll tracking, saved-verse handling, and audio wiring live
/// in [QfReaderShell]. This page only supplies the [ReaderVerseSource] and the
/// play-all toggle callback.
class QuranReaderPage extends StatelessWidget {
  final String surahName;
  final int chapterNumber;
  final int initialVerse;

  const QuranReaderPage({
    super.key,
    required this.surahName,
    required this.chapterNumber,
    this.initialVerse = 1,
  });

  @override
  Widget build(BuildContext context) {
    final audioCubit = getIt<QuranAudioCubit>();

    return BlocProvider<QuranAudioCubit>.value(
      value: audioCubit,
      child: Builder(
        builder: (context) {
          final settingsState = context.read<SettingsBloc>().state;
          final recitationId = settingsState is SettingsLoaded
              ? settingsState.settings.recitationId
              : null;

          return _QuranReaderHost(
            surahName: surahName,
            chapterNumber: chapterNumber,
            initialVerse: initialVerse,
            // Guest (belum login) tidak punya settings, jadi `recitationId`
            // jadi null. Fallback ke qari default (7 - Mishary) agar ayat
            // tetap memuat segmen audio dan murottal bisa diputar.
            recitationId: recitationId ?? const UserSettings().recitationId,
            audioCubit: audioCubit,
          );
        },
      ),
    );
  }
}

class _QuranReaderHost extends StatefulWidget {
  final String surahName;
  final int chapterNumber;
  final int initialVerse;
  final int recitationId;
  final QuranAudioCubit audioCubit;

  const _QuranReaderHost({
    required this.surahName,
    required this.chapterNumber,
    required this.initialVerse,
    required this.recitationId,
    required this.audioCubit,
  });

  @override
  State<_QuranReaderHost> createState() => _QuranReaderHostState();
}

class _QuranReaderHostState extends State<_QuranReaderHost> {
  @override
  void dispose() {
    // Stop playback when leaving the surah reader. The cubit is a shared
    // singleton (provided via BlocProvider.value), so it is NOT closed here.
    widget.audioCubit.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return QfReaderShell(
      verseSource: SurahVerseSource(
        widget.chapterNumber,
        widget.surahName,
        recitationId: widget.recitationId,
      ),
      title: widget.surahName,
      startPosition: Position(
        page: 1,
        surah: widget.chapterNumber,
        verse: widget.initialVerse,
        juz: 0,
        surahNameId: widget.surahName,
        surahNameArabic: '',
      ),
      enableAudio: true,
      onPlayAllPressed: _togglePlayAll,
    );
  }

  void _togglePlayAll() {
    final readerState = context.read<ReaderBloc>().state;
    if (readerState is! ReaderLoaded || readerState.verses.isEmpty) return;

    if (widget.audioCubit.state.isPlaying) {
      widget.audioCubit.pause();
    } else {
      widget.audioCubit.playVerses(readerState.verses);
    }
  }
}

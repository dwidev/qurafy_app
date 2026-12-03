import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../features/saved_verses/presentation/bloc/saved_verses_bloc.dart';
import '../../../../features/saved_verses/presentation/bloc/saved_verses_event.dart';
import '../../../../features/saved_verses/presentation/widgets/add_bookmark_note_sheet.dart';
import '../../../extensions/context_extension.dart';
import '../../qf_snack_bar.dart';

/// Aksi simpan dan favorit untuk satu ayat dari lembar mushaf.
///
/// Ditaruh di `core` karena dipakai dua host berbeda (mode global dan mode sesi
/// plan), dan keduanya harus berperilaku sama dengan reader ayat: bookmark baru
/// membuka catatan lebih dulu, bookmark yang sudah ada langsung dihapus.
extension MushafAyahSaveActions on BuildContext {
  /// Tandai atau lepas tanda favorit ayat.
  void toggleAyahFavorite({
    required int surahNumber,
    required int verseNumber,
  }) {
    read<SavedVersesBloc>().add(
      ToggleFavoriteVerseEvent(
        surahNumber: surahNumber,
        verseNumber: verseNumber,
      ),
    );
  }

  /// Simpan ayat sebagai bookmark, atau hapus bila sudah tersimpan.
  ///
  /// Bookmark baru selalu lewat catatan, sama seperti di reader ayat, supaya
  /// jalur ini tidak menghasilkan bookmark kosong yang berbeda dari jalur lain.
  void toggleAyahBookmark({
    required int surahNumber,
    required String surahName,
    required int verseNumber,
    required bool isBookmarked,
  }) {
    final bloc = read<SavedVersesBloc>();

    if (isBookmarked) {
      bloc.add(
        RemoveBookmarkVerseEvent(
          surahNumber: surahNumber,
          verseNumber: verseNumber,
        ),
      );
      QfSnackBar.success(this, l10n.coreBookmarkRemoved);
      return;
    }

    AddBookmarkNoteSheet.show(
      this,
      surahNumber: surahNumber,
      surahName: surahName,
      verseNumber: verseNumber,
      onSave: (note) {
        bloc.add(
          CreateBookmarkVerseEvent(
            surahNumber: surahNumber,
            verseNumber: verseNumber,
            note: note,
          ),
        );
        QfSnackBar.success(this, l10n.coreBookmarkSaved);
      },
    );
  }
}

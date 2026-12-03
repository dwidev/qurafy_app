import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';

class AddBookmarkNoteSheet extends StatefulWidget {
  final int surahNumber;
  final String surahName;
  final int verseNumber;
  final String? initialNote;
  final ValueChanged<String> onSave;

  const AddBookmarkNoteSheet({
    super.key,
    required this.surahNumber,
    required this.surahName,
    required this.verseNumber,
    this.initialNote,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required int surahNumber,
    required String surahName,
    required int verseNumber,
    String? initialNote,
    required ValueChanged<String> onSave,
  }) {
    final colors = context.colors;

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => AddBookmarkNoteSheet(
        surahNumber: surahNumber,
        surahName: surahName,
        verseNumber: verseNumber,
        initialNote: initialNote,
        onSave: onSave,
      ),
    );
  }

  @override
  State<AddBookmarkNoteSheet> createState() => _AddBookmarkNoteSheetState();
}

class _AddBookmarkNoteSheetState extends State<AddBookmarkNoteSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNote ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: EdgeInsets.only(
        left: QurafySpacing.space4,
        right: QurafySpacing.space4,
        top: QurafySpacing.space4,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle bar
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.edge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  LucideIcons.bookmarkCheck,
                  size: 18,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.savedBookmarkSheetTitle,
                      // Judul sheet: menonjol lewat ukuran 16 dan warna `ink`,
                      // bukan lewat bobot — cukup w500 seperti judul kartu form.
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colors.ink,
                        fontSize: 16.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.savedBookmarkVerseRef(
                        widget.surahName,
                        widget.verseNumber,
                      ),
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(LucideIcons.x, size: 18, color: colors.muted),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Bidang isian memakai QfTextField supaya catatan di sheet ini terasa
          // satu bahan dengan isian form lain; ukuran teks dan padding dioper
          // lewat parameter, bukan dekorasi lokal. maxLines & autofocus tetap
          // seperti semula karena sheet memang dibuka untuk langsung menulis.
          QfTextField(
            controller: _controller,
            hint: context.l10n.savedBookmarkNoteHint,
            maxLines: 4,
            autofocus: true,
            style: typography.body.copyWith(color: colors.ink, fontSize: 13.5),
            onChanged: (_) => setState(() {}),
            // Isian catatan butuh tinggi awal 4 baris, jadi padding vertikal
            // dibuat kecil agar ruang tulis tidak habis oleh bingkai.
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14.0,
              vertical: 12.0,
            ),
          ),
          if (_controller.text.trim().isEmpty) ...[
            const SizedBox(height: 6.0),
            Text(
              context.l10n.savedBookmarkNoteRequired,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.5,
              ),
            ),
          ],
          const SizedBox(height: 16),

          // Action Save Button
          QfButton(
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            label: context.l10n.savedBookmarkSaveButton,
            onPressed: _controller.text.trim().isEmpty
                ? null
                : () {
                    final note = _controller.text.trim();
                    widget.onSave(note);
                    Navigator.pop(context);
                  },
            expand: true,
          ),
        ],
      ),
    );
  }
}

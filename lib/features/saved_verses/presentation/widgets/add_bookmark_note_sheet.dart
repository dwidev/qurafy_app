import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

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
                      'Bookmark & Catatan Tadabbur',
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                        fontSize: 16.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'QS. ${widget.surahName} : Ayat ${widget.verseNumber}',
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

          // Input Textfield
          TextField(
            controller: _controller,
            maxLines: 4,
            autofocus: true,
            style: typography.body.copyWith(color: colors.ink, fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Tuliskan refleksi, doa, atau hikmah dari ayat ini...',
              hintStyle: typography.caption.copyWith(color: colors.faint),
              filled: true,
              fillColor: colors.paper,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colors.edgeSoft),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colors.edgeSoft),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colors.accent, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Action Save Button
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                final note = _controller.text.trim();
                widget.onSave(note);
                Navigator.pop(context);
              },
              child: const Text(
                'Simpan Bookmark',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

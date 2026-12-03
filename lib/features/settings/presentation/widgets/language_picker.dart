import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/localization/locale_cubit.dart';

/// Pemilih bahasa antarmuka: action sheet di iOS, bottom sheet di Android,
/// mengikuti pola pemilih tema. Opsi ditulis dalam nama aslinya
/// ([AppLanguage.nativeName]) supaya pengguna yang salah pilih tetap bisa
/// mengenali bahasanya sendiri untuk kembali.
void showLanguagePicker(BuildContext context) {
  final cubit = context.read<LocaleCubit>();
  final current = cubit.state;
  final l10n = context.l10n;

  if (Theme.of(context).platform == TargetPlatform.iOS) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (dialogContext) => CupertinoActionSheet(
        title: Text(l10n.settingsLanguagePickerTitle),
        actions: [
          for (final language in AppLanguage.values)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                cubit.setLanguage(language);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(language.nativeName),
                  if (language == current) ...[
                    const SizedBox(width: 8),
                    const Icon(CupertinoIcons.checkmark_alt, size: 18),
                  ],
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.commonCancel),
        ),
      ),
    );
    return;
  }

  final colors = context.colors;
  final typography = context.typography;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  l10n.settingsLanguagePickerTitle,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 18.0,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: l10n.commonClose,
                  icon: Icon(Icons.close, color: colors.muted),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final language in AppLanguage.values)
              ListTile(
                title: Text(language.nativeName),
                trailing: language == current
                    ? Icon(Icons.check_circle, color: colors.accent)
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  cubit.setLanguage(language);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

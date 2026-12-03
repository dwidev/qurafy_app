import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/reader/reader_completion_policy.dart';
import '../../../../core/reader/save_context.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import 'group_reader_save_policy.dart';

/// Completion flow untuk sesi Quran Fisik Khatam Bareng (grup/relay).
///
/// Grup tidak punya overlay perasaan — "selesai membaca" cukup dikonfirmasi
/// lewat dialog, lalu sesi disimpan via [GroupReaderSavePolicy]. Policy ini
/// dipasang sebagai [ReaderCompletionPolicy] di [PhysicalTimerShell], sehingga
/// shell tetap agnostic: ia hanya memanggil [complete] tanpa tahu apakah
/// treatment-nya confirm (grup) atau reflection (personal).
class GroupPhysicalCompletionPolicy implements ReaderCompletionPolicy {
  final GroupReaderSavePolicy _savePolicy;

  GroupPhysicalCompletionPolicy(this._savePolicy);

  @override
  bool get hasCompletionFlow => true;

  @override
  Future<bool> complete(BuildContext context, SaveContext saveContext) async {
    final l10n = context.l10n;
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: l10n.khatamGroupFinishReadingTitle,
      message: l10n.khatamGroupFinishReadingBody,
      confirmLabel: l10n.khatamGroupFinishAndSave,
      cancelLabel: l10n.khatamGroupNotYet,
      cancelIsDestructive: true,
    );

    if (confirmed != true) return false;

    await _savePolicy.save(saveContext);
    return true;
  }

  @override
  void onSessionFinished(BuildContext context, dynamic result) {
    // Grup tidak punya navigasi pasca-sesi — host yang pop lewat BlocListener
    // `GroupReadingSessionSaved`.
  }
}

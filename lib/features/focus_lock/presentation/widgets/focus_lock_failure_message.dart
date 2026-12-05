import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/extensions/context_extension.dart';
import '../bloc/focus_lock_state.dart';

/// Pesan kegagalan kunci aplikasi dalam bahasa aktif.
///
/// Service hanya membawa kode kegagalan; teksnya dipilih di presentation agar
/// tidak ada copy Indonesia yang bocor ke mode English.
String focusLockFailureMessage(BuildContext context, FocusLockFailure failure) {
  final l10n = context.l10n;
  return switch (failure.code) {
    'AUTH_DENIED' =>
      defaultTargetPlatform == TargetPlatform.android
          ? l10n.focusAndroidPermissionDenied
          : l10n.focusIosPermissionDenied,
    'PICKER_UNAVAILABLE' => l10n.focusErrorPickerUnavailable,
    'UNSUPPORTED_OS' => l10n.focusErrorUnsupportedOs,
    'EMPTY_SELECTION' => l10n.focusErrorEmptySelection,
    'APPLY_FAILED' => l10n.focusErrorApplyFailed,
    _ => l10n.focusErrorGeneric,
  };
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class QfNativeConfirmDialog {
  QfNativeConfirmDialog._();

  static Future<bool?> show({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
    bool cancelIsDestructive = false,
  }) {
    final l10n = context.l10n;
    final effectiveConfirmLabel = confirmLabel ?? l10n.coreConfirmLabel;
    final effectiveCancelLabel = cancelLabel ?? l10n.commonCancel;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    if (isIOS) {
      return showCupertinoModalPopup<bool>(
        context: context,
        builder: (dialogContext) => CupertinoActionSheet(
          title: Text(title),
          message: Text(message),
          actions: [
            CupertinoActionSheetAction(
              isDestructiveAction: isDestructive,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(effectiveConfirmLabel),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDestructiveAction: cancelIsDestructive,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(effectiveCancelLabel),
          ),
        ),
      );
    }

    final colors = context.colors;
    final typography = context.typography;
    const destructiveColor = Color(0xFFEF4444);

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edgeSoft, width: 1),
        ),
        title: Text(
          title,
          style: typography.body.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 18.0,
            color: colors.ink,
          ),
        ),
        content: Text(
          message,
          style: typography.caption.copyWith(
            color: colors.body,
            fontSize: 14.0,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              effectiveCancelLabel,
              style: typography.caption.copyWith(
                color: cancelIsDestructive ? destructiveColor : colors.muted,
                fontWeight: cancelIsDestructive
                    ? FontWeight.bold
                    : FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              effectiveConfirmLabel,
              style: typography.caption.copyWith(
                color: isDestructive ? destructiveColor : colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

import '../../domain/haid_preview_store.dart';

/// Prompt beranda: "Hari ini mulai haid?" — muncul saat siklus diperkirakan
/// mulai, satu kali per siklus.
///
/// Aplikasi menebak, pengguna yang memutuskan. Menekan "Belum" tidak menggeser
/// apa pun; menekan "Ya" menjeda pengingat salat dan rencana khatam.
///
/// Gaya mengikuti overlay onboarding: blur penuh, tanpa kartu, monokrom.
class HaidPromptOverlay extends StatelessWidget {
  const HaidPromptOverlay({super.key});

  /// Menampilkan prompt; mengembalikan `true` bila pengguna menandai mulai.
  static Future<bool> show(BuildContext context) async {
    final answer = await QfBlurOverlay.show<bool>(
      context,
      semanticsLabel: context.l10n.haidPromptSemanticsLabel,
      child: Theme(data: QurafyTheme.dark, child: const HaidPromptOverlay()),
    );
    final store = HaidPreviewStore.instance;
    if (answer == true) {
      store.startToday();
    } else {
      store.dismissPrompt();
    }
    return answer == true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space5,
          vertical: QurafySpacing.space8,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.haidPromptTitle,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Text(
                  l10n.haidPromptBody,
                  style: typography.body.copyWith(
                    color: colors.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space8),
                QfButton(
                  label: l10n.haidPromptYes,
                  variant: QfButtonVariant.light,
                  size: QfButtonSize.lg,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
                const SizedBox(height: QurafySpacing.space2),
                QfButton(
                  label: l10n.haidPromptNo,
                  variant: QfButtonVariant.ghost,
                  size: QfButtonSize.md,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
